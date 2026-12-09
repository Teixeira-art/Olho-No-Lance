-- OLHO NO LANCE | ETAPA 5 | PostgreSQL
-- DDL (CREATE TABLE) e DML (INSERT INTO)
-- Dados demonstrativos ficticios para fins academicos.
-- Execute no Query Tool do pgAdmin conectado ao banco desejado.
-- Opcional: crie antes um banco chamado olhonolance no pgAdmin.
-- O script usa um schema dedicado para nao afetar tabelas de outros projetos.

BEGIN;
CREATE SCHEMA IF NOT EXISTS olho_no_lance;
SET search_path TO olho_no_lance;

-- Remocao somente das tabelas deste projeto, em ordem de dependencias.
DROP TABLE IF EXISTS jogador_conquista, titulo_coletivo, premiacao_individual,
    estatistica, avaliacao, registro_desempenho, transferencia, contrato,
    jogador_posicao, conquista, clube, jogador CASCADE;

CREATE TABLE jogador (
 id_jogador INTEGER PRIMARY KEY,
 primeiro_nome VARCHAR(60) NOT NULL,
 nome_do_meio VARCHAR(100),
 ultimo_nome VARCHAR(80) NOT NULL,
 data_nascimento DATE NOT NULL,
 nacionalidade VARCHAR(60) NOT NULL,
 altura NUMERIC(3,2) CHECK (altura > 0),
 peso NUMERIC(5,2) CHECK (peso > 0),
 valor_mercado NUMERIC(15,2) NOT NULL CHECK (valor_mercado >= 0)
);

CREATE TABLE jogador_posicao (
 id_jogador INTEGER NOT NULL,
 posicao VARCHAR(50) NOT NULL,
 PRIMARY KEY (id_jogador, posicao),
 FOREIGN KEY (id_jogador) REFERENCES jogador(id_jogador)
);

CREATE TABLE clube (
 id_clube INTEGER PRIMARY KEY,
 nome VARCHAR(100) NOT NULL,
 pais VARCHAR(60) NOT NULL,
 data_fundacao DATE
);

CREATE TABLE contrato (
 id_contrato INTEGER PRIMARY KEY,
 tipo_vinculo VARCHAR(50) NOT NULL,
 data_inicio DATE NOT NULL,
 data_termino DATE,
 valor_contratual NUMERIC(15,2) NOT NULL CHECK (valor_contratual >= 0),
 id_jogador INTEGER NOT NULL REFERENCES jogador(id_jogador),
 id_clube INTEGER NOT NULL REFERENCES clube(id_clube),
 CHECK (data_termino IS NULL OR data_termino >= data_inicio)
);

CREATE TABLE transferencia (
 id_transferencia INTEGER PRIMARY KEY,
 valor_transferencia NUMERIC(15,2) NOT NULL CHECK (valor_transferencia >= 0),
 data_transferencia DATE NOT NULL,
 id_jogador INTEGER NOT NULL REFERENCES jogador(id_jogador),
 id_clube_origem INTEGER NOT NULL REFERENCES clube(id_clube),
 id_clube_destino INTEGER NOT NULL REFERENCES clube(id_clube),
 CHECK (id_clube_origem <> id_clube_destino)
);

-- Entidade fraca: numero_registro e unico dentro de cada jogador.
CREATE TABLE registro_desempenho (
 id_jogador INTEGER NOT NULL REFERENCES jogador(id_jogador),
 numero_registro INTEGER NOT NULL CHECK (numero_registro > 0),
 data_registro DATE NOT NULL,
 PRIMARY KEY (id_jogador, numero_registro)
);

CREATE TABLE avaliacao (
 id_jogador INTEGER NOT NULL,
 numero_registro INTEGER NOT NULL,
 velocidade NUMERIC(5,2) NOT NULL CHECK (velocidade BETWEEN 0 AND 100),
 finalizacao NUMERIC(5,2) NOT NULL CHECK (finalizacao BETWEEN 0 AND 100),
 passe NUMERIC(5,2) NOT NULL CHECK (passe BETWEEN 0 AND 100),
 drible NUMERIC(5,2) NOT NULL CHECK (drible BETWEEN 0 AND 100),
 defesa NUMERIC(5,2) NOT NULL CHECK (defesa BETWEEN 0 AND 100),
 fisico NUMERIC(5,2) NOT NULL CHECK (fisico BETWEEN 0 AND 100),
 PRIMARY KEY (id_jogador, numero_registro),
 FOREIGN KEY (id_jogador, numero_registro)
  REFERENCES registro_desempenho(id_jogador, numero_registro)
);

CREATE TABLE estatistica (
 id_jogador INTEGER NOT NULL,
 numero_registro INTEGER NOT NULL,
 temporada VARCHAR(20) NOT NULL,
 jogos_disputados INTEGER NOT NULL CHECK (jogos_disputados >= 0),
 minutos_jogados INTEGER NOT NULL CHECK (minutos_jogados >= 0),
 gols INTEGER NOT NULL CHECK (gols >= 0),
 assistencias INTEGER NOT NULL CHECK (assistencias >= 0),
 cartoes_amarelos INTEGER NOT NULL CHECK (cartoes_amarelos >= 0),
 cartoes_vermelhos INTEGER NOT NULL CHECK (cartoes_vermelhos >= 0),
 id_clube INTEGER NOT NULL REFERENCES clube(id_clube),
 PRIMARY KEY (id_jogador, numero_registro),
 FOREIGN KEY (id_jogador, numero_registro)
  REFERENCES registro_desempenho(id_jogador, numero_registro)
);

CREATE TABLE conquista (
 id_conquista INTEGER PRIMARY KEY,
 descricao_conquista VARCHAR(250) NOT NULL
);

CREATE TABLE premiacao_individual (
 id_conquista INTEGER PRIMARY KEY REFERENCES conquista(id_conquista),
 nome_premio VARCHAR(100) NOT NULL,
 data_premio DATE NOT NULL
);

CREATE TABLE titulo_coletivo (
 id_conquista INTEGER PRIMARY KEY REFERENCES conquista(id_conquista),
 nome_titulo VARCHAR(100) NOT NULL,
 data_titulo DATE NOT NULL,
 id_clube INTEGER NOT NULL REFERENCES clube(id_clube)
);

CREATE TABLE jogador_conquista (
 id_jogador INTEGER NOT NULL REFERENCES jogador(id_jogador),
 id_conquista INTEGER NOT NULL REFERENCES conquista(id_conquista),
 papel_na_conquista VARCHAR(100) NOT NULL,
 PRIMARY KEY (id_jogador, id_conquista)
);


-- INTEGRIDADE DAS ESPECIALIZACOES TOTAIS E DISJUNTAS
-- Os gatilhos de restricao sao DEFERRABLE INITIALLY DEFERRED:
-- verificam o estado final da transacao, permitindo inserir primeiro a
-- superclasse e depois a subclasse na mesma transacao.
CREATE OR REPLACE FUNCTION verificar_tipo_registro()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE
    v_jogador INTEGER;
    v_numero INTEGER;
    v_total INTEGER;
BEGIN
    IF TG_OP = 'DELETE' THEN
        v_jogador := OLD.id_jogador;
        v_numero := OLD.numero_registro;
    ELSE
        v_jogador := NEW.id_jogador;
        v_numero := NEW.numero_registro;
    END IF;
    -- Se a superclasse foi excluida, nao ha mais especializacao a verificar.
    IF EXISTS (SELECT 1 FROM registro_desempenho
               WHERE id_jogador = v_jogador AND numero_registro = v_numero) THEN
        SELECT (SELECT COUNT(*) FROM avaliacao
                WHERE id_jogador = v_jogador AND numero_registro = v_numero)
             + (SELECT COUNT(*) FROM estatistica
                WHERE id_jogador = v_jogador AND numero_registro = v_numero)
          INTO v_total;
        IF v_total <> 1 THEN
            RAISE EXCEPTION 'Registro (%, %) deve ter exatamente uma subclasse (avaliacao OU estatistica). Encontradas: %',
                v_jogador, v_numero, v_total;
        END IF;
    END IF;
    -- Se a chave mudou, conferir tambem a antiga, que pode ter ficado sem tipo.
    IF TG_OP = 'UPDATE' AND (OLD.id_jogador, OLD.numero_registro)
                           IS DISTINCT FROM (NEW.id_jogador, NEW.numero_registro) THEN
        IF EXISTS (SELECT 1 FROM registro_desempenho
                   WHERE id_jogador = OLD.id_jogador AND numero_registro = OLD.numero_registro) THEN
            SELECT (SELECT COUNT(*) FROM avaliacao WHERE id_jogador = OLD.id_jogador AND numero_registro = OLD.numero_registro)
                 + (SELECT COUNT(*) FROM estatistica WHERE id_jogador = OLD.id_jogador AND numero_registro = OLD.numero_registro)
              INTO v_total;
            IF v_total <> 1 THEN
                RAISE EXCEPTION 'Registro antigo (%, %) ficou sem tipo valido', OLD.id_jogador, OLD.numero_registro;
            END IF;
        END IF;
    END IF;
    RETURN NULL;
END;
$$;

CREATE OR REPLACE FUNCTION verificar_tipo_conquista()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE
    v_id INTEGER;
    v_total INTEGER;
BEGIN
    IF TG_OP = 'DELETE' THEN v_id := OLD.id_conquista;
    ELSE v_id := NEW.id_conquista; END IF;
    IF EXISTS (SELECT 1 FROM conquista WHERE id_conquista = v_id) THEN
        SELECT (SELECT COUNT(*) FROM premiacao_individual WHERE id_conquista = v_id)
             + (SELECT COUNT(*) FROM titulo_coletivo WHERE id_conquista = v_id)
          INTO v_total;
        IF v_total <> 1 THEN
            RAISE EXCEPTION 'Conquista % deve ter exatamente uma subclasse (premiacao OU titulo). Encontradas: %', v_id, v_total;
        END IF;
    END IF;
    IF TG_OP = 'UPDATE' AND OLD.id_conquista IS DISTINCT FROM NEW.id_conquista THEN
        IF EXISTS (SELECT 1 FROM conquista WHERE id_conquista = OLD.id_conquista) THEN
            SELECT (SELECT COUNT(*) FROM premiacao_individual WHERE id_conquista = OLD.id_conquista)
                 + (SELECT COUNT(*) FROM titulo_coletivo WHERE id_conquista = OLD.id_conquista)
              INTO v_total;
            IF v_total <> 1 THEN
                RAISE EXCEPTION 'Conquista antiga % ficou sem tipo valido', OLD.id_conquista;
            END IF;
        END IF;
    END IF;
    RETURN NULL;
END;
$$;

-- Fixar o esquema de resolucao dos nomes dentro das funcoes PL/pgSQL.
-- Necessario porque o SET search_path da transacao de criacao nao persiste
-- necessariamente em sessoes posteriores do pgAdmin.
ALTER FUNCTION olho_no_lance.verificar_tipo_registro()
    SET search_path = olho_no_lance, pg_catalog;
ALTER FUNCTION olho_no_lance.verificar_tipo_conquista()
    SET search_path = olho_no_lance, pg_catalog;

CREATE CONSTRAINT TRIGGER ct_registro_tipo
AFTER INSERT OR UPDATE OR DELETE ON registro_desempenho
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW
EXECUTE FUNCTION verificar_tipo_registro();
CREATE CONSTRAINT TRIGGER ct_avaliacao_tipo
AFTER INSERT OR UPDATE OR DELETE ON avaliacao
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW
EXECUTE FUNCTION verificar_tipo_registro();
CREATE CONSTRAINT TRIGGER ct_estatistica_tipo
AFTER INSERT OR UPDATE OR DELETE ON estatistica
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW
EXECUTE FUNCTION verificar_tipo_registro();
CREATE CONSTRAINT TRIGGER ct_conquista_tipo
AFTER INSERT OR UPDATE OR DELETE ON conquista
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW
EXECUTE FUNCTION verificar_tipo_conquista();
CREATE CONSTRAINT TRIGGER ct_premiacao_tipo
AFTER INSERT OR UPDATE OR DELETE ON premiacao_individual
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW
EXECUTE FUNCTION verificar_tipo_conquista();
CREATE CONSTRAINT TRIGGER ct_titulo_tipo
AFTER INSERT OR UPDATE OR DELETE ON titulo_coletivo
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW
EXECUTE FUNCTION verificar_tipo_conquista();

-- POPULACAO: 10 jogadores e 10 clubes.
-- Valores, datas, transferencias e conquistas sao cenarios ficticios,
-- sem compromisso com a carreira real dos atletas citados.
INSERT INTO jogador VALUES
(1,'Neymar',NULL,'Junior','1992-02-05','Brasileira',1.75,68,60000000),
(2,'Lionel','Andres','Messi','1987-06-24','Argentina',1.70,72,35000000),
(3,'Cristiano',NULL,'Ronaldo','1985-02-05','Portuguesa',1.87,83,30000000),
(4,'Kylian',NULL,'Mbappe','1998-12-20','Francesa',1.78,73,180000000),
(5,'Vinicius',NULL,'Junior','2000-07-12','Brasileira',1.76,73,150000000),
(6,'Erling',NULL,'Haaland','2000-07-21','Norueguesa',1.94,88,175000000),
(7,'Kevin','De','Bruyne','1991-06-28','Belga',1.81,70,45000000),
(8,'Jude',NULL,'Bellingham','2003-06-29','Inglesa',1.86,75,170000000),
(9,'Mohamed',NULL,'Salah','1992-06-15','Egipcia',1.75,71,55000000),
(10,'Robert',NULL,'Lewandowski','1988-08-21','Polonesa',1.85,81,25000000);

INSERT INTO jogador_posicao VALUES
(1,'Ponta-esquerda'),(1,'Meia-atacante'),(2,'Ponta-direita'),
(3,'Centroavante'),(4,'Centroavante'),(5,'Ponta-esquerda'),
(6,'Centroavante'),(7,'Meia-central'),(8,'Meia-central'),
(9,'Ponta-direita'),(10,'Centroavante'),(8,'Meia-atacante');

INSERT INTO clube VALUES
(1,'Santos','Brasil','1912-04-14'),
(2,'Barcelona','Espanha','1899-11-29'),
(3,'Real Madrid','Espanha','1902-03-06'),
(4,'Manchester City','Inglaterra','1894-04-16'),
(5,'Liverpool','Inglaterra','1892-06-03'),
(6,'Paris Saint-Germain','Franca','1970-08-12'),
(7,'Bayern de Munique','Alemanha','1900-02-27'),
(8,'Manchester United','Inglaterra','1878-03-05'),
(9,'Al Nassr','Arabia Saudita','1955-10-24'),
(10,'Inter Miami','Estados Unidos','2018-01-29');

INSERT INTO contrato VALUES
(1,'Profissional','2025-01-01','2026-12-31',15000000,1,1),
(2,'Profissional','2023-07-01','2026-12-31',25000000,2,10),
(3,'Profissional','2023-01-01','2026-12-31',30000000,3,9),
(4,'Profissional','2024-07-01','2029-06-30',40000000,4,3),
(5,'Profissional','2018-07-01','2027-06-30',20000000,5,3),
(6,'Profissional','2022-07-01','2027-06-30',30000000,6,4),
(7,'Profissional','2015-07-01','2026-06-30',18000000,7,4),
(8,'Profissional','2023-07-01','2029-06-30',25000000,8,3),
(9,'Profissional','2017-07-01','2027-06-30',22000000,9,5),
(10,'Profissional','2022-07-01','2026-06-30',17000000,10,2);

INSERT INTO transferencia VALUES
(1,0,'2025-01-01',1,6,1),
(2,0,'2023-07-01',2,6,10),
(3,0,'2023-01-01',3,8,9),
(4,0,'2024-07-01',4,6,3),
(5,45000000,'2018-07-01',5,2,3),
(6,60000000,'2022-07-01',6,7,4),
(7,50000000,'2015-07-01',7,8,4),
(8,100000000,'2023-07-01',8,7,3),
(9,42000000,'2017-07-01',9,2,5),
(10,45000000,'2022-07-01',10,7,2);

-- Cada jogador tem dois registros: 1 = avaliacao; 2 = estatistica.
INSERT INTO registro_desempenho (id_jogador,numero_registro,data_registro)
SELECT id_jogador,1,DATE '2025-06-01' FROM jogador;
INSERT INTO registro_desempenho (id_jogador,numero_registro,data_registro)
SELECT id_jogador,2,DATE '2025-07-01' FROM jogador;

INSERT INTO avaliacao VALUES
(1,1,89,84,82,94,36,65),
(2,1,78,92,91,96,34,64),
(3,1,82,94,80,86,35,79),
(4,1,97,91,79,92,39,76),
(5,1,95,82,77,93,30,69),
(6,1,88,95,65,78,45,90),
(7,1,70,82,96,85,62,73),
(8,1,84,84,86,87,72,85),
(9,1,90,87,82,90,45,70),
(10,1,72,93,77,80,42,79);

INSERT INTO estatistica VALUES
(1,2,'2024/2025',25,1900,15,12,4,0,6),
(2,2,'2024/2025',30,2400,22,14,2,0,10),
(3,2,'2024/2025',28,2300,26,5,3,0,9),
(4,2,'2024/2025',32,2600,29,8,4,0,3),
(5,2,'2024/2025',31,2500,18,10,5,0,3),
(6,2,'2024/2025',29,2350,27,4,3,0,4),
(7,2,'2024/2025',25,2000,7,16,3,0,4),
(8,2,'2024/2025',32,2600,17,9,6,0,3),
(9,2,'2024/2025',31,2550,21,12,2,0,5),
(10,2,'2024/2025',30,2450,24,6,3,0,2);

-- 20 conquistas: 10 premios individuais e 10 titulos coletivos.
INSERT INTO conquista (id_conquista,descricao_conquista)
SELECT n, 'Premiacao individual demonstrativa ' || n FROM generate_series(1,10) AS n;
INSERT INTO conquista (id_conquista,descricao_conquista)
SELECT n, 'Titulo coletivo demonstrativo ' || n FROM generate_series(11,20) AS n;

INSERT INTO premiacao_individual (id_conquista,nome_premio,data_premio)
SELECT n, 'Premio de destaque ' || n, DATE '2025-12-01' FROM generate_series(1,10) AS n;

INSERT INTO titulo_coletivo (id_conquista,nome_titulo,data_titulo,id_clube)
SELECT n, 'Campeonato demonstrativo ' || (n-10), DATE '2025-05-30',
       (ARRAY[1,10,9,3,3,4,4,3,5,2])[n-10]
FROM generate_series(11,20) AS n;

INSERT INTO jogador_conquista VALUES
(1,1,'Premiado'),(2,2,'Premiado'),(3,3,'Premiado'),(4,4,'Premiado'),
(5,5,'Premiado'),(6,6,'Premiado'),(7,7,'Premiado'),(8,8,'Premiado'),
(9,9,'Premiado'),(10,10,'Premiado'),
(1,11,'Titular'),(2,12,'Capitao'),(3,13,'Titular'),(4,14,'Titular'),
(5,15,'Titular'),(6,16,'Titular'),(7,17,'Capitao'),(8,18,'Titular'),
(9,19,'Titular'),(10,20,'Titular');

COMMIT;

-- VERIFICACAO: todas as tabelas devem possuir pelo menos 10 tuplas.
SET search_path TO olho_no_lance;
SELECT 'jogador' AS tabela, COUNT(*) AS total FROM jogador
UNION ALL SELECT 'jogador_posicao',COUNT(*) FROM jogador_posicao
UNION ALL SELECT 'clube',COUNT(*) FROM clube
UNION ALL SELECT 'contrato',COUNT(*) FROM contrato
UNION ALL SELECT 'transferencia',COUNT(*) FROM transferencia
UNION ALL SELECT 'registro_desempenho',COUNT(*) FROM registro_desempenho
UNION ALL SELECT 'avaliacao',COUNT(*) FROM avaliacao
UNION ALL SELECT 'estatistica',COUNT(*) FROM estatistica
UNION ALL SELECT 'conquista',COUNT(*) FROM conquista
UNION ALL SELECT 'premiacao_individual',COUNT(*) FROM premiacao_individual
UNION ALL SELECT 'titulo_coletivo',COUNT(*) FROM titulo_coletivo
UNION ALL SELECT 'jogador_conquista',COUNT(*) FROM jogador_conquista
ORDER BY tabela;

-- Verifica nos dados inseridos se ha registros sem subclasse ou com duas subclasses.
SELECT 'registro_desempenho' AS superclasse, COUNT(*) AS inconsistencias
FROM registro_desempenho r
LEFT JOIN avaliacao a USING (id_jogador,numero_registro)
LEFT JOIN estatistica e USING (id_jogador,numero_registro)
WHERE (CASE WHEN a.id_jogador IS NOT NULL THEN 1 ELSE 0 END +
       CASE WHEN e.id_jogador IS NOT NULL THEN 1 ELSE 0 END) <> 1
UNION ALL
SELECT 'conquista', COUNT(*) FROM conquista c
LEFT JOIN premiacao_individual p USING (id_conquista)
LEFT JOIN titulo_coletivo t USING (id_conquista)
WHERE (CASE WHEN p.id_conquista IS NOT NULL THEN 1 ELSE 0 END +
       CASE WHEN t.id_conquista IS NOT NULL THEN 1 ELSE 0 END) <> 1;

-- As especializacoes sao impostas por gatilhos de restricao diferidos.
-- As consultas acima tambem verificam os dados carregados.

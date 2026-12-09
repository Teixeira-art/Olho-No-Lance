--
-- PostgreSQL database dump
--

\restrict 5jaDq32cIrfcmjd8m1QiUvyIXuzNh91tcrSfRecC9LiDW44CRwcwoJsoSPE3Qzu

-- Dumped from database version 18.6
-- Dumped by pg_dump version 18.6

-- Started on 2026-12-09 16:12:38

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- TOC entry 6 (class 2615 OID 16385)
-- Name: olho_no_lance; Type: SCHEMA; Schema: -; Owner: olho_admin
--

CREATE SCHEMA olho_no_lance;


ALTER SCHEMA olho_no_lance OWNER TO olho_admin;

--
-- TOC entry 238 (class 1255 OID 16616)
-- Name: atualizar_valor_mercado(integer, numeric); Type: PROCEDURE; Schema: olho_no_lance; Owner: olho_admin
--

CREATE PROCEDURE olho_no_lance.atualizar_valor_mercado(IN p_id_jogador integer, IN p_novo_valor numeric)
    LANGUAGE plpgsql
    AS $$
BEGIN
 IF p_novo_valor IS NULL OR p_novo_valor < 0 OR p_novo_valor::text IN ('NaN','Infinity','-Infinity') THEN
  RAISE EXCEPTION 'Valor de mercado invalido.';
 END IF;
 UPDATE olho_no_lance.jogador SET valor_mercado = p_novo_valor
 WHERE id_jogador = p_id_jogador;
 IF NOT FOUND THEN
  RAISE EXCEPTION 'Jogador % nao encontrado.', p_id_jogador;
 END IF;
END $$;


ALTER PROCEDURE olho_no_lance.atualizar_valor_mercado(IN p_id_jogador integer, IN p_novo_valor numeric) OWNER TO olho_admin;

--
-- TOC entry 237 (class 1255 OID 16617)
-- Name: validar_data_transferencia(); Type: FUNCTION; Schema: olho_no_lance; Owner: olho_admin
--

CREATE FUNCTION olho_no_lance.validar_data_transferencia() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE v_nascimento DATE;
BEGIN
 SELECT data_nascimento INTO v_nascimento FROM olho_no_lance.jogador
 WHERE id_jogador = NEW.id_jogador;
 IF NEW.data_transferencia < v_nascimento THEN
  RAISE EXCEPTION 'Transferencia anterior ao nascimento do jogador %.', NEW.id_jogador;
 END IF;
 RETURN NEW;
END $$;


ALTER FUNCTION olho_no_lance.validar_data_transferencia() OWNER TO olho_admin;

--
-- TOC entry 251 (class 1255 OID 16598)
-- Name: verificar_tipo_conquista(); Type: FUNCTION; Schema: olho_no_lance; Owner: olho_admin
--

CREATE FUNCTION olho_no_lance.verificar_tipo_conquista() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'olho_no_lance', 'pg_catalog'
    AS $$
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


ALTER FUNCTION olho_no_lance.verificar_tipo_conquista() OWNER TO olho_admin;

--
-- TOC entry 250 (class 1255 OID 16597)
-- Name: verificar_tipo_registro(); Type: FUNCTION; Schema: olho_no_lance; Owner: olho_admin
--

CREATE FUNCTION olho_no_lance.verificar_tipo_registro() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'olho_no_lance', 'pg_catalog'
    AS $$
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


ALTER FUNCTION olho_no_lance.verificar_tipo_registro() OWNER TO olho_admin;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- TOC entry 230 (class 1259 OID 16485)
-- Name: avaliacao; Type: TABLE; Schema: olho_no_lance; Owner: olho_admin
--

CREATE TABLE olho_no_lance.avaliacao (
    id_jogador integer NOT NULL,
    numero_registro integer NOT NULL,
    velocidade numeric(5,2) NOT NULL,
    finalizacao numeric(5,2) NOT NULL,
    passe numeric(5,2) NOT NULL,
    drible numeric(5,2) NOT NULL,
    defesa numeric(5,2) NOT NULL,
    fisico numeric(5,2) NOT NULL,
    CONSTRAINT avaliacao_defesa_check CHECK (((defesa >= (0)::numeric) AND (defesa <= (100)::numeric))),
    CONSTRAINT avaliacao_drible_check CHECK (((drible >= (0)::numeric) AND (drible <= (100)::numeric))),
    CONSTRAINT avaliacao_finalizacao_check CHECK (((finalizacao >= (0)::numeric) AND (finalizacao <= (100)::numeric))),
    CONSTRAINT avaliacao_fisico_check CHECK (((fisico >= (0)::numeric) AND (fisico <= (100)::numeric))),
    CONSTRAINT avaliacao_passe_check CHECK (((passe >= (0)::numeric) AND (passe <= (100)::numeric))),
    CONSTRAINT avaliacao_velocidade_check CHECK (((velocidade >= (0)::numeric) AND (velocidade <= (100)::numeric)))
);


ALTER TABLE olho_no_lance.avaliacao OWNER TO olho_admin;

--
-- TOC entry 226 (class 1259 OID 16412)
-- Name: clube; Type: TABLE; Schema: olho_no_lance; Owner: olho_admin
--

CREATE TABLE olho_no_lance.clube (
    id_clube integer NOT NULL,
    nome character varying(100) NOT NULL,
    pais character varying(60) NOT NULL,
    data_fundacao date
);


ALTER TABLE olho_no_lance.clube OWNER TO olho_admin;

--
-- TOC entry 232 (class 1259 OID 16540)
-- Name: conquista; Type: TABLE; Schema: olho_no_lance; Owner: olho_admin
--

CREATE TABLE olho_no_lance.conquista (
    id_conquista integer NOT NULL,
    descricao_conquista character varying(250) NOT NULL
);


ALTER TABLE olho_no_lance.conquista OWNER TO olho_admin;

--
-- TOC entry 227 (class 1259 OID 16420)
-- Name: contrato; Type: TABLE; Schema: olho_no_lance; Owner: olho_admin
--

CREATE TABLE olho_no_lance.contrato (
    id_contrato integer NOT NULL,
    tipo_vinculo character varying(50) NOT NULL,
    data_inicio date NOT NULL,
    data_termino date,
    valor_contratual numeric(15,2) NOT NULL,
    id_jogador integer NOT NULL,
    id_clube integer NOT NULL,
    CONSTRAINT contrato_check CHECK (((data_termino IS NULL) OR (data_termino >= data_inicio))),
    CONSTRAINT contrato_valor_contratual_check CHECK ((valor_contratual >= (0)::numeric))
);


ALTER TABLE olho_no_lance.contrato OWNER TO olho_admin;

--
-- TOC entry 231 (class 1259 OID 16509)
-- Name: estatistica; Type: TABLE; Schema: olho_no_lance; Owner: olho_admin
--

CREATE TABLE olho_no_lance.estatistica (
    id_jogador integer NOT NULL,
    numero_registro integer NOT NULL,
    temporada character varying(20) NOT NULL,
    jogos_disputados integer NOT NULL,
    minutos_jogados integer NOT NULL,
    gols integer NOT NULL,
    assistencias integer NOT NULL,
    cartoes_amarelos integer NOT NULL,
    cartoes_vermelhos integer NOT NULL,
    id_clube integer NOT NULL,
    CONSTRAINT estatistica_assistencias_check CHECK ((assistencias >= 0)),
    CONSTRAINT estatistica_cartoes_amarelos_check CHECK ((cartoes_amarelos >= 0)),
    CONSTRAINT estatistica_cartoes_vermelhos_check CHECK ((cartoes_vermelhos >= 0)),
    CONSTRAINT estatistica_gols_check CHECK ((gols >= 0)),
    CONSTRAINT estatistica_jogos_disputados_check CHECK ((jogos_disputados >= 0)),
    CONSTRAINT estatistica_minutos_jogados_check CHECK ((minutos_jogados >= 0))
);


ALTER TABLE olho_no_lance.estatistica OWNER TO olho_admin;

--
-- TOC entry 224 (class 1259 OID 16386)
-- Name: jogador; Type: TABLE; Schema: olho_no_lance; Owner: olho_admin
--

CREATE TABLE olho_no_lance.jogador (
    id_jogador integer NOT NULL,
    primeiro_nome character varying(60) NOT NULL,
    nome_do_meio character varying(100),
    ultimo_nome character varying(80) NOT NULL,
    data_nascimento date NOT NULL,
    nacionalidade character varying(60) NOT NULL,
    altura numeric(3,2),
    peso numeric(5,2),
    valor_mercado numeric(15,2) NOT NULL,
    CONSTRAINT jogador_altura_check CHECK ((altura > (0)::numeric)),
    CONSTRAINT jogador_peso_check CHECK ((peso > (0)::numeric)),
    CONSTRAINT jogador_valor_mercado_check CHECK ((valor_mercado >= (0)::numeric))
);


ALTER TABLE olho_no_lance.jogador OWNER TO olho_admin;

--
-- TOC entry 235 (class 1259 OID 16579)
-- Name: jogador_conquista; Type: TABLE; Schema: olho_no_lance; Owner: olho_admin
--

CREATE TABLE olho_no_lance.jogador_conquista (
    id_jogador integer NOT NULL,
    id_conquista integer NOT NULL,
    papel_na_conquista character varying(100) NOT NULL
);


ALTER TABLE olho_no_lance.jogador_conquista OWNER TO olho_admin;

--
-- TOC entry 225 (class 1259 OID 16400)
-- Name: jogador_posicao; Type: TABLE; Schema: olho_no_lance; Owner: olho_admin
--

CREATE TABLE olho_no_lance.jogador_posicao (
    id_jogador integer NOT NULL,
    posicao character varying(50) NOT NULL
);


ALTER TABLE olho_no_lance.jogador_posicao OWNER TO olho_admin;

--
-- TOC entry 233 (class 1259 OID 16547)
-- Name: premiacao_individual; Type: TABLE; Schema: olho_no_lance; Owner: olho_admin
--

CREATE TABLE olho_no_lance.premiacao_individual (
    id_conquista integer NOT NULL,
    nome_premio character varying(100) NOT NULL,
    data_premio date NOT NULL
);


ALTER TABLE olho_no_lance.premiacao_individual OWNER TO olho_admin;

--
-- TOC entry 229 (class 1259 OID 16471)
-- Name: registro_desempenho; Type: TABLE; Schema: olho_no_lance; Owner: olho_admin
--

CREATE TABLE olho_no_lance.registro_desempenho (
    id_jogador integer NOT NULL,
    numero_registro integer NOT NULL,
    data_registro date NOT NULL,
    CONSTRAINT registro_desempenho_numero_registro_check CHECK ((numero_registro > 0))
);


ALTER TABLE olho_no_lance.registro_desempenho OWNER TO olho_admin;

--
-- TOC entry 234 (class 1259 OID 16560)
-- Name: titulo_coletivo; Type: TABLE; Schema: olho_no_lance; Owner: olho_admin
--

CREATE TABLE olho_no_lance.titulo_coletivo (
    id_conquista integer NOT NULL,
    nome_titulo character varying(100) NOT NULL,
    data_titulo date NOT NULL,
    id_clube integer NOT NULL
);


ALTER TABLE olho_no_lance.titulo_coletivo OWNER TO olho_admin;

--
-- TOC entry 228 (class 1259 OID 16443)
-- Name: transferencia; Type: TABLE; Schema: olho_no_lance; Owner: olho_admin
--

CREATE TABLE olho_no_lance.transferencia (
    id_transferencia integer NOT NULL,
    valor_transferencia numeric(15,2) NOT NULL,
    data_transferencia date NOT NULL,
    id_jogador integer NOT NULL,
    id_clube_origem integer NOT NULL,
    id_clube_destino integer NOT NULL,
    CONSTRAINT transferencia_check CHECK ((id_clube_origem <> id_clube_destino)),
    CONSTRAINT transferencia_valor_transferencia_check CHECK ((valor_transferencia >= (0)::numeric))
);


ALTER TABLE olho_no_lance.transferencia OWNER TO olho_admin;

--
-- TOC entry 236 (class 1259 OID 16611)
-- Name: vw_ficha_jogador; Type: VIEW; Schema: olho_no_lance; Owner: olho_admin
--

CREATE VIEW olho_no_lance.vw_ficha_jogador AS
 SELECT j.id_jogador,
    concat_ws(' '::text, j.primeiro_nome, j.nome_do_meio, j.ultimo_nome) AS jogador,
    j.nacionalidade,
    j.valor_mercado,
    p.posicoes,
    ct.clubes_vigentes,
    COALESCE(e.jogos, (0)::bigint) AS total_jogos,
    COALESCE(e.gols, (0)::bigint) AS total_gols,
    COALESCE(e.assistencias, (0)::bigint) AS total_assistencias,
    a.nota_media,
    COALESCE(t.transferencias, (0)::bigint) AS total_transferencias,
    COALESCE(t.valor_total, (0)::numeric) AS valor_total_transferencias,
    COALESCE(k.premios, (0)::bigint) AS total_premios,
    COALESCE(k.titulos, (0)::bigint) AS total_titulos
   FROM ((((((olho_no_lance.jogador j
     LEFT JOIN ( SELECT jogador_posicao.id_jogador,
            string_agg((jogador_posicao.posicao)::text, ', '::text ORDER BY (jogador_posicao.posicao)::text) AS posicoes
           FROM olho_no_lance.jogador_posicao
          GROUP BY jogador_posicao.id_jogador) p ON ((p.id_jogador = j.id_jogador)))
     LEFT JOIN ( SELECT ct_1.id_jogador,
            string_agg(DISTINCT (c.nome)::text, ', '::text ORDER BY (c.nome)::text) AS clubes_vigentes
           FROM (olho_no_lance.contrato ct_1
             JOIN olho_no_lance.clube c ON ((c.id_clube = ct_1.id_clube)))
          WHERE ((ct_1.data_inicio <= CURRENT_DATE) AND ((ct_1.data_termino IS NULL) OR (ct_1.data_termino >= CURRENT_DATE)))
          GROUP BY ct_1.id_jogador) ct ON ((ct.id_jogador = j.id_jogador)))
     LEFT JOIN ( SELECT estatistica.id_jogador,
            sum(estatistica.jogos_disputados) AS jogos,
            sum(estatistica.gols) AS gols,
            sum(estatistica.assistencias) AS assistencias
           FROM olho_no_lance.estatistica
          GROUP BY estatistica.id_jogador) e ON ((e.id_jogador = j.id_jogador)))
     LEFT JOIN ( SELECT avaliacao.id_jogador,
            round(avg(((((((avaliacao.velocidade + avaliacao.finalizacao) + avaliacao.passe) + avaliacao.drible) + avaliacao.defesa) + avaliacao.fisico) / 6.0)), 2) AS nota_media
           FROM olho_no_lance.avaliacao
          GROUP BY avaliacao.id_jogador) a ON ((a.id_jogador = j.id_jogador)))
     LEFT JOIN ( SELECT transferencia.id_jogador,
            count(*) AS transferencias,
            sum(transferencia.valor_transferencia) AS valor_total
           FROM olho_no_lance.transferencia
          GROUP BY transferencia.id_jogador) t ON ((t.id_jogador = j.id_jogador)))
     LEFT JOIN ( SELECT jc.id_jogador,
            count(pi.id_conquista) AS premios,
            count(tc.id_conquista) AS titulos
           FROM ((olho_no_lance.jogador_conquista jc
             LEFT JOIN olho_no_lance.premiacao_individual pi ON ((pi.id_conquista = jc.id_conquista)))
             LEFT JOIN olho_no_lance.titulo_coletivo tc ON ((tc.id_conquista = jc.id_conquista)))
          GROUP BY jc.id_jogador) k ON ((k.id_jogador = j.id_jogador)));


ALTER VIEW olho_no_lance.vw_ficha_jogador OWNER TO olho_admin;

--
-- TOC entry 5134 (class 0 OID 16485)
-- Dependencies: 230
-- Data for Name: avaliacao; Type: TABLE DATA; Schema: olho_no_lance; Owner: olho_admin
--

COPY olho_no_lance.avaliacao (id_jogador, numero_registro, velocidade, finalizacao, passe, drible, defesa, fisico) FROM stdin;
11	1	72.00	96.00	85.00	83.00	48.00	85.00
12	1	67.00	79.00	94.00	86.00	92.00	90.00
13	1	91.00	88.00	88.00	91.00	52.00	74.00
14	1	89.00	85.00	91.00	88.00	84.00	90.00
15	1	84.00	93.00	79.00	86.00	49.00	87.00
16	1	95.00	89.00	86.00	96.00	42.00	69.00
17	1	97.00	79.00	86.00	89.00	83.00	83.00
18	1	78.00	60.00	80.00	74.00	96.00	94.00
19	1	55.00	22.00	78.00	48.00	94.00	88.00
20	1	50.00	20.00	75.00	45.00	96.00	90.00
1	1	78.00	82.00	84.00	90.00	35.00	59.00
2	1	76.00	87.00	89.00	90.00	33.00	63.00
3	1	67.00	88.00	75.00	78.00	33.00	75.00
4	1	96.00	91.00	80.00	92.00	29.00	76.00
5	1	93.00	85.00	80.00	91.00	31.00	71.00
6	1	87.00	92.00	71.00	80.00	47.00	89.00
7	1	65.00	80.00	92.00	82.00	60.00	68.00
8	1	79.00	86.00	83.00	88.00	79.00	85.00
9	1	84.00	83.00	83.00	86.00	45.00	72.00
10	1	67.00	85.00	79.00	80.00	44.00	80.00
\.


--
-- TOC entry 5130 (class 0 OID 16412)
-- Dependencies: 226
-- Data for Name: clube; Type: TABLE DATA; Schema: olho_no_lance; Owner: olho_admin
--

COPY olho_no_lance.clube (id_clube, nome, pais, data_fundacao) FROM stdin;
1	Santos	Brasil	1912-04-14
2	Barcelona	Espanha	1899-11-29
3	Real Madrid	Espanha	1902-03-06
4	Manchester City	Inglaterra	1894-04-16
5	Liverpool	Inglaterra	1892-06-03
6	Paris Saint-Germain	Franca	1970-08-12
7	Bayern de Munique	Alemanha	1900-02-27
8	Manchester United	Inglaterra	1878-03-05
9	Al Nassr	Arabia Saudita	1955-10-24
10	Inter Miami	Estados Unidos	2018-01-29
11	Arsenal	Inglaterra	\N
12	Atlético Mineiro	Brasil	\N
13	Corinthians	Brasil	\N
14	Cruzeiro	Brasil	\N
15	Flamengo	Brasil	\N
16	Fluminense	Brasil	\N
17	Fortaleza	Brasil	\N
18	Grêmio	Brasil	\N
19	Internacional	Brasil	\N
20	Palmeiras	Brasil	\N
21	São Paulo	Brasil	\N
22	Vasco da Gama	Brasil	\N
23	Al Hilal	Arabia Saudita	\N
24	Basel	Suica	\N
25	Borussia Dortmund	Alemanha	\N
26	Chelsea	Inglaterra	\N
27	Genk	Belgica	\N
28	Juventus	Italia	\N
29	Lech Poznan	Polonia	\N
30	Monaco	Monaco	\N
31	Napoli	Italia	\N
32	Red Bull Salzburg	Austria	\N
33	Seleção Argentina	Argentina	\N
34	Seleção Brasileira	Brasil	\N
35	Seleção Francesa	Franca	\N
36	Seleção Portuguesa	Portugal	\N
37	Sporting	Portugal	\N
38	Wolfsburg	Alemanha	\N
39	Atlético de Madrid	Espanha	\N
40	Celtic	Escocia	\N
41	Inter de Milão	Italia	\N
42	Peñarol	Uruguai	\N
43	Seleção Espanhola	Espanha	\N
44	Seleção Inglesa	Inglaterra	\N
45	Tottenham	Inglaterra	\N
46	Villarreal	Espanha	\N
\.


--
-- TOC entry 5136 (class 0 OID 16540)
-- Dependencies: 232
-- Data for Name: conquista; Type: TABLE DATA; Schema: olho_no_lance; Owner: olho_admin
--

COPY olho_no_lance.conquista (id_conquista, descricao_conquista) FROM stdin;
1	Campeonato Paulista - 2010 - Santos
2	Campeonato Paulista - 2011 - Santos
3	Campeonato Paulista - 2012 - Santos
4	Copa do Brasil - 2010 - Santos
5	Libertadores - 2011 - Santos
6	Recopa Sul-Americana - 2012 - Santos
7	Champions League - 2015 - Barcelona
8	La Liga - 2015 - Barcelona
9	La Liga - 2016 - Barcelona
10	Copa do Rei - 2015 - Barcelona
11	Copa do Rei - 2016 - Barcelona
12	Copa do Rei - 2017 - Barcelona
13	Supercopa da Espanha - 2013 - Barcelona
14	Mundial de Clubes - 2015 - Barcelona
15	Ligue 1 - 2018 - Paris Saint-Germain
16	Ligue 1 - 2019 - Paris Saint-Germain
17	Ligue 1 - 2020 - Paris Saint-Germain
18	Ligue 1 - 2022 - Paris Saint-Germain
19	Ligue 1 - 2023 - Paris Saint-Germain
20	Copa da França - 2018 - Paris Saint-Germain
21	Copa da França - 2020 - Paris Saint-Germain
22	Copa da França - 2021 - Paris Saint-Germain
23	Copa da Liga Francesa - 2018 - Paris Saint-Germain
24	Copa da Liga Francesa - 2020 - Paris Saint-Germain
25	Supercopa da França - 2018 - Paris Saint-Germain
26	Supercopa da França - 2020 - Paris Saint-Germain
27	Supercopa da França - 2022 - Paris Saint-Germain
28	Campeonato Saudita - 2024 - Al Hilal
29	Copa das Confederações - 2013 - Seleção Brasileira
30	Ouro Olímpico - 2016 - Seleção Brasileira
31	Sul-Americano Sub-20 - 2011 - Seleção Brasileira
32	Rei da América - 2011
33	Rei da América - 2012
34	Prêmio Puskas - 2011
35	Artilheiro da Champions League - 2015
36	Artilheiro da Libertadores - 2012
37	Artilheiro da Copa do Brasil - 2010
38	Artilheiro do Campeonato Paulista - 2012
39	Artilheiro da Copa do Rei - 2015
40	Melhor Jogador da Ligue 1 - 2018
41	Melhor Jogador da Copa das Confederações - 2013
42	Champions League - 2006 - Barcelona
43	Champions League - 2009 - Barcelona
44	Champions League - 2011 - Barcelona
45	La Liga - 2005 - Barcelona
46	La Liga - 2006 - Barcelona
47	La Liga - 2009 - Barcelona
48	La Liga - 2010 - Barcelona
49	La Liga - 2011 - Barcelona
50	La Liga - 2013 - Barcelona
51	La Liga - 2018 - Barcelona
52	La Liga - 2019 - Barcelona
53	Copa do Rei - 2009 - Barcelona
54	Copa do Rei - 2012 - Barcelona
55	Copa do Rei - 2018 - Barcelona
56	Copa do Rei - 2021 - Barcelona
57	Supercopa da Espanha - 2006 - Barcelona
58	Supercopa da Espanha - 2009 - Barcelona
59	Supercopa da Espanha - 2010 - Barcelona
60	Supercopa da Espanha - 2011 - Barcelona
61	Supercopa da Espanha - 2016 - Barcelona
62	Supercopa da Espanha - 2018 - Barcelona
63	Mundial de Clubes - 2009 - Barcelona
64	Mundial de Clubes - 2011 - Barcelona
65	Supercopa da UEFA - 2009 - Barcelona
66	Supercopa da UEFA - 2011 - Barcelona
67	Supercopa da UEFA - 2015 - Barcelona
68	Leagues Cup - 2023 - Inter Miami
69	Supporters Shield - 2024 - Inter Miami
70	MLS Cup - 2025 - Inter Miami
71	Copa do Mundo - 2022 - Seleção Argentina
72	Copa América - 2021 - Seleção Argentina
73	Copa América - 2024 - Seleção Argentina
74	Finalissima - 2022 - Seleção Argentina
75	Ouro Olímpico - 2008 - Seleção Argentina
76	Mundial Sub-20 - 2005 - Seleção Argentina
77	Bola de Ouro - 2009
78	Bola de Ouro - 2010
79	Bola de Ouro - 2011
80	Bola de Ouro - 2012
81	Bola de Ouro - 2015
82	Bola de Ouro - 2019
83	Bola de Ouro - 2021
84	Bola de Ouro - 2023
85	Melhor Jogador do Mundo FIFA - 2009
86	Melhor Jogador do Mundo FIFA - 2019
87	Melhor Jogador do Mundo FIFA - 2022
88	Melhor Jogador do Mundo FIFA - 2023
89	Chuteira de Ouro Europeia - 2010
90	Chuteira de Ouro Europeia - 2012
91	Chuteira de Ouro Europeia - 2013
92	Chuteira de Ouro Europeia - 2017
93	Chuteira de Ouro Europeia - 2018
94	Chuteira de Ouro Europeia - 2019
95	Melhor Jogador da UEFA - 2009
96	Melhor Jogador da UEFA - 2011
97	Melhor Jogador da UEFA - 2015
98	Golden Boy - 2005
99	Melhor Jogador da Copa do Mundo - 2014
100	Melhor Jogador da Copa do Mundo - 2022
101	Artilheiro da Champions League - 2009
102	Artilheiro da Champions League - 2010
103	Artilheiro da Champions League - 2011
104	Artilheiro da Champions League - 2012
105	Artilheiro da Champions League - 2015
106	Artilheiro da Champions League - 2019
107	Artilheiro da La Liga - 2010
108	Artilheiro da La Liga - 2012
109	Artilheiro da La Liga - 2013
110	Artilheiro da La Liga - 2017
111	Artilheiro da La Liga - 2018
112	Artilheiro da La Liga - 2019
113	Artilheiro da La Liga - 2020
114	Artilheiro da La Liga - 2021
115	Artilheiro da Copa do Rei - 2009
116	Artilheiro da Copa do Rei - 2011
117	Artilheiro da Copa do Rei - 2014
118	Artilheiro da Copa do Rei - 2015
119	Artilheiro da Copa do Rei - 2016
120	Artilheiro da Copa do Rei - 2017
121	Artilheiro da Copa América - 2021
122	MVP da MLS - 2024
123	MVP da MLS - 2025
124	Artilheiro da MLS - 2025
125	Artilheiro da Leagues Cup - 2023
126	Melhor Jogador da Leagues Cup - 2023
127	Artilheiro do Mundial Sub-20 - 2005
128	Supercopa de Portugal - 2002 - Sporting
129	Champions League - 2008 - Manchester United
130	Premier League - 2007 - Manchester United
131	Premier League - 2008 - Manchester United
132	Premier League - 2009 - Manchester United
133	Copa da Inglaterra - 2004 - Manchester United
134	Copa da Liga Inglesa - 2006 - Manchester United
135	Copa da Liga Inglesa - 2009 - Manchester United
136	Supercopa da Inglaterra - 2007 - Manchester United
137	Mundial de Clubes - 2008 - Manchester United
138	Champions League - 2014 - Real Madrid
139	Champions League - 2016 - Real Madrid
140	Champions League - 2017 - Real Madrid
141	Champions League - 2018 - Real Madrid
142	La Liga - 2012 - Real Madrid
143	La Liga - 2017 - Real Madrid
144	Copa do Rei - 2011 - Real Madrid
145	Copa do Rei - 2014 - Real Madrid
146	Supercopa da Espanha - 2012 - Real Madrid
147	Supercopa da Espanha - 2017 - Real Madrid
148	Supercopa da UEFA - 2014 - Real Madrid
149	Supercopa da UEFA - 2017 - Real Madrid
150	Mundial de Clubes - 2014 - Real Madrid
151	Mundial de Clubes - 2016 - Real Madrid
152	Mundial de Clubes - 2017 - Real Madrid
153	Serie A Italiana - 2019 - Juventus
154	Serie A Italiana - 2020 - Juventus
155	Copa da Itália - 2021 - Juventus
156	Supercopa da Itália - 2018 - Juventus
157	Supercopa da Itália - 2020 - Juventus
158	Copa dos Campeões Árabes - 2023 - Al Nassr
159	Eurocopa - 2016 - Seleção Portuguesa
160	Liga das Nações - 2019 - Seleção Portuguesa
161	Liga das Nações - 2025 - Seleção Portuguesa
162	Bola de Ouro - 2008
163	Bola de Ouro - 2013
164	Bola de Ouro - 2014
165	Bola de Ouro - 2016
166	Bola de Ouro - 2017
167	Melhor Jogador do Mundo FIFA - 2008
168	Melhor Jogador do Mundo FIFA - 2016
169	Melhor Jogador do Mundo FIFA - 2017
170	Melhor Jogador da UEFA - 2014
171	Melhor Jogador da UEFA - 2016
172	Melhor Jogador da UEFA - 2017
173	Chuteira de Ouro Europeia - 2008
174	Chuteira de Ouro Europeia - 2011
175	Chuteira de Ouro Europeia - 2014
176	Chuteira de Ouro Europeia - 2015
177	Prêmio Puskas - 2009
178	Artilheiro da Champions League - 2008
179	Artilheiro da Champions League - 2013
180	Artilheiro da Champions League - 2014
181	Artilheiro da Champions League - 2015
182	Artilheiro da Champions League - 2016
183	Artilheiro da Champions League - 2017
184	Artilheiro da Champions League - 2018
185	Artilheiro da Premier League - 2008
186	Artilheiro da La Liga - 2011
187	Artilheiro da La Liga - 2014
188	Artilheiro da La Liga - 2015
189	Artilheiro da Serie A Italiana - 2021
190	Artilheiro da Eurocopa - 2021
191	Artilheiro do Campeonato Saudita - 2024
192	Artilheiro do Campeonato Saudita - 2025
193	Ligue 1 - 2017 - Monaco
194	Copa Gambardella Sub-19 - 2016 - Monaco
195	Ligue 1 - 2024 - Paris Saint-Germain
196	Copa da França - 2024 - Paris Saint-Germain
197	Supercopa da França - 2019 - Paris Saint-Germain
198	Supercopa da França - 2023 - Paris Saint-Germain
199	Supercopa da UEFA - 2024 - Real Madrid
200	Copa Intercontinental FIFA - 2024 - Real Madrid
201	Copa do Mundo - 2018 - Seleção Francesa
202	Liga das Nações - 2021 - Seleção Francesa
203	Eurocopa Sub-19 - 2016 - Seleção Francesa
204	Golden Boy - 2017
205	Troféu Kopa - 2018
206	Artilheiro da Ligue 1 - 2019
207	Artilheiro da Ligue 1 - 2020
208	Artilheiro da Ligue 1 - 2021
209	Artilheiro da Ligue 1 - 2022
210	Artilheiro da Ligue 1 - 2023
211	Artilheiro da Ligue 1 - 2024
212	Melhor Jogador da Ligue 1 - 2019
213	Melhor Jogador da Ligue 1 - 2021
214	Melhor Jogador da Ligue 1 - 2022
215	Melhor Jogador da Ligue 1 - 2023
216	Melhor Jogador da Ligue 1 - 2024
217	Melhor Jogador Jovem da Copa do Mundo - 2018
218	Artilheiro da Copa do Mundo - 2022
219	Artilheiro da Champions League - 2024
220	Chuteira de Ouro Europeia - 2025
221	Artilheiro da La Liga - 2025
222	Champions League - 2022 - Real Madrid
223	Champions League - 2024 - Real Madrid
224	La Liga - 2020 - Real Madrid
225	La Liga - 2022 - Real Madrid
226	La Liga - 2024 - Real Madrid
227	Copa do Rei - 2023 - Real Madrid
228	Supercopa da Espanha - 2020 - Real Madrid
229	Supercopa da Espanha - 2022 - Real Madrid
230	Supercopa da Espanha - 2024 - Real Madrid
231	Supercopa da UEFA - 2022 - Real Madrid
232	Mundial de Clubes - 2018 - Real Madrid
233	Mundial de Clubes - 2022 - Real Madrid
234	Sul-Americano Sub-15 - 2015 - Seleção Brasileira
235	Sul-Americano Sub-17 - 2017 - Seleção Brasileira
236	Melhor Jogador do Mundo FIFA - 2024
237	Melhor Jogador da Champions League - 2024
238	Melhor Jovem da Champions League - 2022
239	Melhor Jogador da La Liga - 2023
240	Melhor Jogador do Mundial de Clubes - 2022
241	Melhor Jogador da Copa Intercontinental - 2024
242	Artilheiro do Sul-Americano Sub-17 - 2017
243	Campeonato Austríaco - 2019 - Red Bull Salzburg
244	Campeonato Austríaco - 2020 - Red Bull Salzburg
245	Copa da Áustria - 2019 - Red Bull Salzburg
246	Copa da Áustria - 2020 - Red Bull Salzburg
247	Copa da Alemanha - 2021 - Borussia Dortmund
248	Champions League - 2023 - Manchester City
249	Premier League - 2023 - Manchester City
250	Premier League - 2024 - Manchester City
251	Copa da Inglaterra - 2023 - Manchester City
252	Copa da Inglaterra - 2026 - Manchester City
253	Copa da Liga Inglesa - 2026 - Manchester City
254	Supercopa da UEFA - 2023 - Manchester City
255	Mundial de Clubes - 2023 - Manchester City
256	Supercopa da Inglaterra - 2024 - Manchester City
257	Golden Boy - 2020
258	Chuteira de Ouro Europeia - 2023
259	Melhor Jogador da UEFA - 2023
260	Artilheiro da Premier League - 2023
261	Artilheiro da Premier League - 2024
262	Artilheiro da Premier League - 2026
263	Artilheiro da Champions League - 2021
264	Artilheiro da Champions League - 2023
265	Artilheiro do Mundial Sub-20 - 2019
266	Melhor Jogador da Premier League - 2023
267	Melhor Jogador Norueguês - 2020
268	Melhor Jogador Norueguês - 2021
269	Melhor Jogador Norueguês - 2022
270	Melhor Jogador Norueguês - 2023
271	Melhor Jogador Norueguês - 2024
272	Melhor Jogador Norueguês - 2025
273	Campeonato Belga - 2011 - Genk
274	Copa da Bélgica - 2009 - Genk
275	Supercopa da Bélgica - 2011 - Genk
276	Copa da Alemanha - 2015 - Wolfsburg
277	Supercopa da Alemanha - 2015 - Wolfsburg
278	Premier League - 2018 - Manchester City
279	Premier League - 2019 - Manchester City
280	Premier League - 2021 - Manchester City
281	Premier League - 2022 - Manchester City
282	Copa da Inglaterra - 2019 - Manchester City
283	Copa da Liga Inglesa - 2016 - Manchester City
284	Copa da Liga Inglesa - 2018 - Manchester City
285	Copa da Liga Inglesa - 2019 - Manchester City
286	Copa da Liga Inglesa - 2020 - Manchester City
287	Copa da Liga Inglesa - 2021 - Manchester City
288	Supercopa da Inglaterra - 2019 - Manchester City
289	Supercopa da Itália - 2025 - Napoli
290	Melhor Jogador da Alemanha - 2015
291	Melhor Jogador da Premier League - 2020
292	Melhor Jogador da Premier League - 2022
293	Jogador do Ano PFA - 2020
294	Jogador do Ano PFA - 2021
295	Artilheiro da Copa da Liga Inglesa - 2016
296	Golden Boy - 2023
297	Troféu Kopa - 2023
298	Melhor Jogador da Bundesliga - 2023
299	Melhor Jogador da La Liga - 2024
300	Revelação da Bundesliga VDV - 2021
301	Melhor Jogador VDV - 2023
302	Campeonato Suíço - 2013 - Basel
303	Campeonato Suíço - 2014 - Basel
304	Premier League - 2015 - Chelsea
305	Copa da Liga Inglesa - 2015 - Chelsea
306	Champions League - 2019 - Liverpool
307	Premier League - 2020 - Liverpool
308	Premier League - 2025 - Liverpool
309	Copa da Inglaterra - 2022 - Liverpool
310	Copa da Liga Inglesa - 2022 - Liverpool
311	Copa da Liga Inglesa - 2024 - Liverpool
312	Supercopa da Inglaterra - 2022 - Liverpool
313	Supercopa da UEFA - 2019 - Liverpool
314	Mundial de Clubes - 2019 - Liverpool
315	Melhor Jogador Africano - 2017
316	Melhor Jogador Africano - 2018
317	Prêmio Puskas - 2018
318	Artilheiro da Premier League - 2018
319	Artilheiro da Premier League - 2019
320	Artilheiro da Premier League - 2022
321	Artilheiro da Premier League - 2025
322	Jogador do Ano PFA - 2018
323	Jogador do Ano PFA - 2022
324	Jogador do Ano PFA - 2025
325	Melhor Jogador da Premier League - 2018
326	Melhor Jogador da Premier League - 2025
327	Melhor Jogador do Mundial de Clubes - 2019
328	Melhor Jogador do Campeonato Suíço - 2013
329	Campeonato Polonês - 2010 - Lech Poznan
330	Copa da Polônia - 2009 - Lech Poznan
331	Supercopa da Polônia - 2009 - Lech Poznan
332	Bundesliga - 2011 - Borussia Dortmund
333	Bundesliga - 2012 - Borussia Dortmund
334	Copa da Alemanha - 2012 - Borussia Dortmund
335	Supercopa da Alemanha - 2013 - Borussia Dortmund
336	Bundesliga - 2015 - Bayern de Munique
337	Bundesliga - 2016 - Bayern de Munique
338	Bundesliga - 2017 - Bayern de Munique
339	Bundesliga - 2018 - Bayern de Munique
340	Bundesliga - 2019 - Bayern de Munique
341	Bundesliga - 2020 - Bayern de Munique
342	Bundesliga - 2021 - Bayern de Munique
343	Bundesliga - 2022 - Bayern de Munique
344	Copa da Alemanha - 2016 - Bayern de Munique
345	Copa da Alemanha - 2019 - Bayern de Munique
346	Copa da Alemanha - 2020 - Bayern de Munique
347	Supercopa da Alemanha - 2016 - Bayern de Munique
348	Supercopa da Alemanha - 2017 - Bayern de Munique
349	Supercopa da Alemanha - 2018 - Bayern de Munique
350	Supercopa da Alemanha - 2020 - Bayern de Munique
351	Supercopa da Alemanha - 2021 - Bayern de Munique
352	Champions League - 2020 - Bayern de Munique
353	Supercopa da UEFA - 2020 - Bayern de Munique
354	Mundial de Clubes - 2020 - Bayern de Munique
355	La Liga - 2023 - Barcelona
356	La Liga - 2025 - Barcelona
357	La Liga - 2026 - Barcelona
358	Copa do Rei - 2025 - Barcelona
359	Supercopa da Espanha - 2023 - Barcelona
360	Supercopa da Espanha - 2025 - Barcelona
361	Supercopa da Espanha - 2026 - Barcelona
362	Melhor Jogador do Mundo FIFA - 2020
363	Melhor Jogador do Mundo FIFA - 2021
364	Melhor Jogador da UEFA - 2020
365	Chuteira de Ouro Europeia - 2021
366	Chuteira de Ouro Europeia - 2022
367	Artilheiro da Bundesliga - 2014
368	Artilheiro da Bundesliga - 2016
369	Artilheiro da Bundesliga - 2018
370	Artilheiro da Bundesliga - 2019
371	Artilheiro da Bundesliga - 2020
372	Artilheiro da Bundesliga - 2021
373	Artilheiro da Bundesliga - 2022
374	Artilheiro da Champions League - 2020
375	Artilheiro da La Liga - 2023
376	Troféu Gerd Muller - 2021
377	Troféu Gerd Muller - 2022
378	Melhor Jogador do Mundial de Clubes - 2020
379	Melhor Jogador Alemão do Ano - 2020
380	Melhor Jogador Alemão do Ano - 2021
381	Bundesliga - 2025 - Bayern de Munique
382	Bundesliga - 2026 - Bayern de Munique
383	Copa da Alemanha - 2026 - Bayern de Munique
384	Supercopa da Alemanha - 2025 - Bayern de Munique
385	Chuteira de Ouro Europeia - 2024
386	Chuteira de Ouro Europeia - 2026
387	Artilheiro da Premier League - 2016
388	Artilheiro da Premier League - 2017
389	Artilheiro da Premier League - 2021
390	Artilheiro da Bundesliga - 2024
391	Artilheiro da Bundesliga - 2025
392	Artilheiro da Bundesliga - 2026
393	Artilheiro da Copa da Alemanha - 2026
394	Artilheiro da Champions League - 2024
395	Artilheiro da Copa do Mundo - 2018
396	Artilheiro da Eurocopa - 2024
397	Melhor Jogador Jovem PFA - 2015
398	Líder de Assistências da Premier League - 2021
399	Supercopa da UEFA - 2018 - Atlético de Madrid
400	Eurocopa - 2024 - Seleção Espanhola
401	Liga das Nações - 2023 - Seleção Espanhola
402	Eurocopa Sub-19 - 2015 - Seleção Espanhola
403	Bola de Ouro - 2024
404	Melhor Jogador da Champions League - 2023
405	Melhor Jogador da Eurocopa - 2024
406	Melhor Jogador da Liga das Nações - 2023
407	Melhor Jogador do Mundial de Clubes - 2023
408	Copa de Portugal - 2019 - Sporting
409	Copa da Liga Portuguesa - 2019 - Sporting
410	Artilheiro da Champions League - 2025
411	Artilheiro da Supercopa da Espanha - 2026
412	Campeonato Uruguaio - 2016 - Peñarol
413	Bola de Prata do Mundial Sub-20 - 2017
414	Serie A Italiana - 2021 - Inter de Milão
415	Serie A Italiana - 2024 - Inter de Milão
416	Serie A Italiana - 2026 - Inter de Milão
417	Copa da Itália - 2022 - Inter de Milão
418	Copa da Itália - 2023 - Inter de Milão
419	Supercopa da Itália - 2021 - Inter de Milão
420	Supercopa da Itália - 2022 - Inter de Milão
421	Supercopa da Itália - 2023 - Inter de Milão
422	Artilheiro da Serie A Italiana - 2024
423	Artilheiro da Serie A Italiana - 2026
424	Melhor Jogador da Serie A Italiana - 2024
425	Artilheiro da Copa América - 2024
426	Artilheiro do Sul-Americano Sub-20 - 2017
427	Copa da Alemanha - 2017 - Borussia Dortmund
428	Ligue 1 - 2025 - Paris Saint-Germain
429	Ligue 1 - 2026 - Paris Saint-Germain
430	Copa da França - 2025 - Paris Saint-Germain
431	Supercopa da França - 2024 - Paris Saint-Germain
432	Supercopa da França - 2025 - Paris Saint-Germain
433	Champions League - 2025 - Paris Saint-Germain
434	Champions League - 2026 - Paris Saint-Germain
435	Supercopa da UEFA - 2025 - Paris Saint-Germain
436	Copa Intercontinental FIFA - 2025 - Paris Saint-Germain
437	Bola de Ouro - 2025
438	Melhor Jogador do Mundo FIFA - 2025
439	Melhor Jogador da Champions League - 2025
440	Melhor Jogador da Ligue 1 - 2025
441	Melhor Jogador da Ligue 1 - 2026
442	Artilheiro da Ligue 1 - 2025
443	Revelação da Bundesliga VDV - 2017
444	Supercopa da Alemanha - 2019 - Borussia Dortmund
445	Melhor Jogador Marroquino - 2021
446	Melhor Jogador Marroquino - 2022
447	Melhor Jogador Jovem Africano - 2018
448	Melhor Jogador Jovem Africano - 2019
449	Campeonato Escocês - 2014 - Celtic
450	Campeonato Escocês - 2015 - Celtic
451	Copa da Liga Escocesa - 2015 - Celtic
452	Melhor Jogador da UEFA - 2019
453	Melhor Defensor da Champions League - 2019
454	Jogador do Ano PFA - 2019
455	Melhor Jogador da Premier League - 2019
456	Campeonato Gaúcho - 2013 - Internacional
457	Campeonato Gaúcho - 2014 - Internacional
458	Campeonato Gaúcho - 2015 - Internacional
459	Campeonato Gaúcho - 2016 - Internacional
460	Copa América - 2019 - Seleção Brasileira
461	Troféu Yashin - 2019
462	Melhor Goleiro do Mundo FIFA - 2019
463	Melhor Goleiro da Champions League - 2019
464	Melhor Goleiro da Copa América - 2019
465	Luva de Ouro da Premier League - 2019
466	Luva de Ouro da Premier League - 2022
467	La Liga - 2014 - Atlético de Madrid
468	Copa do Rei - 2013 - Atlético de Madrid
469	Europa League - 2012 - Atlético de Madrid
470	Supercopa da UEFA - 2012 - Atlético de Madrid
471	Premier League - 2017 - Chelsea
472	Copa da Inglaterra - 2018 - Chelsea
473	Troféu Yashin - 2022
474	Melhor Goleiro do Mundo FIFA - 2018
475	Luva de Ouro da Copa do Mundo - 2018
476	Luva de Ouro da Premier League - 2017
477	Troféu Zamora - 2013
478	Troféu Zamora - 2014
479	Troféu Zamora - 2020
480	Melhor Goleiro da Champions League - 2022
\.


--
-- TOC entry 5131 (class 0 OID 16420)
-- Dependencies: 227
-- Data for Name: contrato; Type: TABLE DATA; Schema: olho_no_lance; Owner: olho_admin
--

COPY olho_no_lance.contrato (id_contrato, tipo_vinculo, data_inicio, data_termino, valor_contratual, id_jogador, id_clube) FROM stdin;
1	Profissional	2025-01-01	2026-12-31	15000000.00	1	1
2	Profissional	2023-07-01	2026-12-31	25000000.00	2	10
3	Profissional	2023-01-01	2026-12-31	30000000.00	3	9
4	Profissional	2024-07-01	2029-06-30	40000000.00	4	3
5	Profissional	2018-07-01	2027-06-30	20000000.00	5	3
6	Profissional	2022-07-01	2027-06-30	30000000.00	6	4
7	Profissional	2015-07-01	2026-06-30	18000000.00	7	4
8	Profissional	2023-07-01	2029-06-30	25000000.00	8	3
9	Profissional	2017-07-01	2027-06-30	22000000.00	9	5
10	Profissional	2022-07-01	2026-06-30	17000000.00	10	2
11	Definitivo	2026-12-02	2029-12-02	6750000.00	7	4
12	Definitivo	2026-12-02	2029-12-02	3750000.00	10	2
13	Definitivo	2023-08-12	2027-06-30	25000000.00	11	7
14	Definitivo	2019-07-04	2027-06-30	12000000.00	12	4
15	Definitivo	2022-07-15	2028-06-30	12000000.00	13	2
16	Definitivo	2018-07-01	2029-06-30	16000000.00	14	3
17	Definitivo	2018-07-04	2029-06-30	15000000.00	15	41
18	Definitivo	2023-08-12	2028-06-30	20000000.00	16	6
19	Definitivo	2021-07-06	2029-06-30	15000000.00	17	6
20	Definitivo	2018-01-01	2027-06-30	18000000.00	18	5
21	Definitivo	2018-07-19	2027-06-30	10000000.00	19	5
22	Definitivo	2018-08-09	2027-06-30	15000000.00	20	3
\.


--
-- TOC entry 5135 (class 0 OID 16509)
-- Dependencies: 231
-- Data for Name: estatistica; Type: TABLE DATA; Schema: olho_no_lance; Owner: olho_admin
--

COPY olho_no_lance.estatistica (id_jogador, numero_registro, temporada, jogos_disputados, minutos_jogados, gols, assistencias, cartoes_amarelos, cartoes_vermelhos, id_clube) FROM stdin;
11	2	2025/2026	48	4100	50	10	4	0	7
12	2	2025/2026	32	2600	3	6	7	0	4
13	2	2025/2026	45	3650	23	17	5	0	2
14	2	2025/2026	49	4200	9	10	6	0	3
15	2	2025/2026	46	3650	25	6	5	0	41
16	2	2025/2026	43	3100	25	14	3	0	6
17	2	2025/2026	46	3900	8	13	6	0	6
18	2	2025/2026	46	4050	4	2	5	0	5
19	2	2025/2026	39	3510	0	1	2	0	5
20	2	2025/2026	47	4230	0	0	1	0	3
1	2	2026 (estim.)	22	1672	13	11	4	0	6
2	2	2026 (estim.)	28	2240	21	13	2	0	10
3	2	2026/27 (estim.)	14	1150	13	3	2	0	9
4	2	2026/27 (estim.)	15	1219	14	4	2	0	3
5	2	2026/27 (estim.)	15	1210	9	5	2	0	3
6	2	2026/27 (estim.)	14	1134	13	2	1	0	4
7	2	2026/27 (estim.)	12	960	3	8	1	0	4
8	2	2026/27 (estim.)	14	1138	7	4	3	0	3
9	2	2026/27 (estim.)	14	1152	9	5	1	0	5
10	2	2026/27 (estim.)	13	1062	10	3	1	0	2
\.


--
-- TOC entry 5128 (class 0 OID 16386)
-- Dependencies: 224
-- Data for Name: jogador; Type: TABLE DATA; Schema: olho_no_lance; Owner: olho_admin
--

COPY olho_no_lance.jogador (id_jogador, primeiro_nome, nome_do_meio, ultimo_nome, data_nascimento, nacionalidade, altura, peso, valor_mercado) FROM stdin;
2	Lionel	Andres	Messi	1987-06-24	Argentina	1.70	72.00	35000000.00
3	Cristiano	\N	Ronaldo	1985-02-05	Portuguesa	1.87	83.00	30000000.00
4	Kylian	\N	Mbappe	1998-12-20	Francesa	1.78	73.00	180000000.00
5	Vinicius	\N	Junior	2000-07-12	Brasileira	1.76	73.00	150000000.00
6	Erling	\N	Haaland	2000-07-21	Norueguesa	1.94	88.00	175000000.00
7	Kevin	De	Bruyne	1991-06-28	Belga	1.81	70.00	45000000.00
8	Jude	\N	Bellingham	2003-06-29	Inglesa	1.86	75.00	170000000.00
9	Mohamed	\N	Salah	1992-06-15	Egipcia	1.75	71.00	55000000.00
10	Robert	\N	Lewandowski	1988-08-21	Polonesa	1.85	81.00	25000000.00
11	Harry	Edward	Kane	1993-07-28	Inglaterra	1.88	86.00	60000000.00
12	Rodrigo	Hernández	Cascante	1996-06-22	Espanha	1.91	82.00	100000000.00
13	Raphael	Dias	Belloli	1996-12-14	Brasil	1.76	68.00	80000000.00
14	Federico	Santiago	Valverde	1998-07-22	Uruguai	1.82	78.00	120000000.00
15	Lautaro	Javier	Martínez	1997-08-22	Argentina	1.74	72.00	90000000.00
16	Ousmane	\N	Dembélé	1997-05-15	Franca	1.78	67.00	100000000.00
17	Achraf	\N	Hakimi	1998-11-04	Marrocos	1.81	73.00	80000000.00
18	Virgil	van	Dijk	1991-07-08	Paises Baixos	1.95	92.00	25000000.00
19	Alisson	Ramses	Becker	1992-10-02	Brasil	1.93	91.00	25000000.00
20	Thibaut	\N	Courtois	1992-05-11	Belgica	2.00	96.00	25000000.00
500	Lucas	Teixeira	Holanda	2005-12-08	Brasileira	\N	\N	0.00
1	Meymar	\N	Junior	1992-02-05	Brasileira	1.75	68.00	60000000.00
\.


--
-- TOC entry 5139 (class 0 OID 16579)
-- Dependencies: 235
-- Data for Name: jogador_conquista; Type: TABLE DATA; Schema: olho_no_lance; Owner: olho_admin
--

COPY olho_no_lance.jogador_conquista (id_jogador, id_conquista, papel_na_conquista) FROM stdin;
1	1	Campeão
1	2	Campeão
1	3	Campeão
1	4	Campeão
1	5	Campeão
1	6	Campeão
1	7	Campeão
1	8	Campeão
1	9	Campeão
1	10	Campeão
1	11	Campeão
1	12	Campeão
1	13	Campeão
1	14	Campeão
1	15	Campeão
1	16	Campeão
1	17	Campeão
1	18	Campeão
1	19	Campeão
1	20	Campeão
1	21	Campeão
1	22	Campeão
1	23	Campeão
1	24	Campeão
1	25	Campeão
1	26	Campeão
1	27	Campeão
1	28	Campeão
1	29	Campeão
1	30	Campeão
1	31	Campeão
1	32	Vencedor
1	33	Vencedor
1	34	Vencedor
1	35	Vencedor
1	36	Vencedor
1	37	Vencedor
1	38	Vencedor
1	39	Vencedor
1	40	Vencedor
1	41	Vencedor
2	42	Campeão
2	43	Campeão
2	44	Campeão
2	7	Campeão
2	45	Campeão
2	46	Campeão
2	47	Campeão
2	48	Campeão
2	49	Campeão
2	50	Campeão
2	8	Campeão
2	9	Campeão
2	51	Campeão
2	52	Campeão
2	53	Campeão
2	54	Campeão
2	10	Campeão
2	11	Campeão
2	12	Campeão
2	55	Campeão
2	56	Campeão
2	57	Campeão
2	58	Campeão
2	59	Campeão
2	60	Campeão
2	13	Campeão
2	61	Campeão
2	62	Campeão
2	63	Campeão
2	64	Campeão
2	14	Campeão
2	65	Campeão
2	66	Campeão
2	67	Campeão
2	18	Campeão
2	19	Campeão
2	27	Campeão
2	68	Campeão
2	69	Campeão
2	70	Campeão
2	71	Campeão
2	72	Campeão
2	73	Campeão
2	74	Campeão
2	75	Campeão
2	76	Campeão
2	77	Vencedor
2	78	Vencedor
2	79	Vencedor
2	80	Vencedor
2	81	Vencedor
2	82	Vencedor
2	83	Vencedor
2	84	Vencedor
2	85	Vencedor
2	86	Vencedor
2	87	Vencedor
2	88	Vencedor
2	89	Vencedor
2	90	Vencedor
2	91	Vencedor
2	92	Vencedor
2	93	Vencedor
2	94	Vencedor
2	95	Vencedor
2	96	Vencedor
2	97	Vencedor
2	98	Vencedor
2	99	Vencedor
2	100	Vencedor
2	101	Vencedor
2	102	Vencedor
2	103	Vencedor
2	104	Vencedor
2	105	Vencedor
2	106	Vencedor
2	107	Vencedor
2	108	Vencedor
2	109	Vencedor
2	110	Vencedor
2	111	Vencedor
2	112	Vencedor
2	113	Vencedor
2	114	Vencedor
2	115	Vencedor
2	116	Vencedor
2	117	Vencedor
2	118	Vencedor
2	119	Vencedor
2	120	Vencedor
2	121	Vencedor
2	122	Vencedor
2	123	Vencedor
2	124	Vencedor
2	125	Vencedor
2	126	Vencedor
2	127	Vencedor
3	128	Campeão
3	129	Campeão
3	130	Campeão
3	131	Campeão
3	132	Campeão
3	133	Campeão
3	134	Campeão
3	135	Campeão
3	136	Campeão
3	137	Campeão
3	138	Campeão
3	139	Campeão
3	140	Campeão
3	141	Campeão
3	142	Campeão
3	143	Campeão
3	144	Campeão
3	145	Campeão
3	146	Campeão
3	147	Campeão
3	148	Campeão
3	149	Campeão
3	150	Campeão
3	151	Campeão
3	152	Campeão
3	153	Campeão
3	154	Campeão
3	155	Campeão
3	156	Campeão
3	157	Campeão
3	158	Campeão
3	159	Campeão
3	160	Campeão
3	161	Campeão
3	162	Vencedor
3	163	Vencedor
3	164	Vencedor
3	165	Vencedor
3	166	Vencedor
3	167	Vencedor
3	168	Vencedor
3	169	Vencedor
3	170	Vencedor
3	171	Vencedor
3	172	Vencedor
3	173	Vencedor
3	174	Vencedor
3	175	Vencedor
3	176	Vencedor
3	177	Vencedor
3	178	Vencedor
3	179	Vencedor
3	180	Vencedor
3	181	Vencedor
3	182	Vencedor
3	183	Vencedor
3	184	Vencedor
3	185	Vencedor
3	186	Vencedor
3	187	Vencedor
3	188	Vencedor
3	189	Vencedor
3	190	Vencedor
3	191	Vencedor
3	192	Vencedor
4	193	Campeão
4	194	Campeão
4	15	Campeão
4	16	Campeão
4	17	Campeão
4	18	Campeão
4	19	Campeão
4	195	Campeão
4	20	Campeão
4	21	Campeão
4	22	Campeão
4	196	Campeão
4	23	Campeão
4	24	Campeão
4	197	Campeão
4	26	Campeão
4	198	Campeão
4	199	Campeão
4	200	Campeão
4	201	Campeão
4	202	Campeão
4	203	Campeão
4	204	Vencedor
4	205	Vencedor
4	206	Vencedor
4	207	Vencedor
4	208	Vencedor
4	209	Vencedor
4	210	Vencedor
4	211	Vencedor
4	212	Vencedor
4	213	Vencedor
4	214	Vencedor
4	215	Vencedor
4	216	Vencedor
4	217	Vencedor
4	218	Vencedor
4	219	Vencedor
4	220	Vencedor
4	221	Vencedor
5	222	Campeão
5	223	Campeão
5	224	Campeão
5	225	Campeão
5	226	Campeão
5	227	Campeão
5	228	Campeão
5	229	Campeão
5	230	Campeão
5	231	Campeão
5	199	Campeão
5	232	Campeão
5	233	Campeão
5	200	Campeão
5	234	Campeão
5	235	Campeão
5	236	Vencedor
5	237	Vencedor
5	238	Vencedor
5	239	Vencedor
5	240	Vencedor
5	241	Vencedor
5	242	Vencedor
6	243	Campeão
6	244	Campeão
6	245	Campeão
6	246	Campeão
6	247	Campeão
6	248	Campeão
6	249	Campeão
6	250	Campeão
6	251	Campeão
6	252	Campeão
6	253	Campeão
6	254	Campeão
6	255	Campeão
6	256	Campeão
6	257	Vencedor
6	258	Vencedor
6	259	Vencedor
6	260	Vencedor
6	261	Vencedor
6	262	Vencedor
6	263	Vencedor
6	264	Vencedor
6	265	Vencedor
6	266	Vencedor
6	267	Vencedor
6	268	Vencedor
6	269	Vencedor
6	270	Vencedor
6	271	Vencedor
6	272	Vencedor
7	273	Campeão
7	274	Campeão
7	275	Campeão
7	276	Campeão
7	277	Campeão
7	278	Campeão
7	279	Campeão
7	280	Campeão
7	281	Campeão
7	249	Campeão
7	250	Campeão
7	248	Campeão
7	282	Campeão
7	251	Campeão
7	283	Campeão
7	284	Campeão
7	285	Campeão
7	286	Campeão
7	287	Campeão
7	288	Campeão
7	256	Campeão
7	255	Campeão
7	289	Campeão
7	290	Vencedor
7	291	Vencedor
7	292	Vencedor
7	293	Vencedor
7	294	Vencedor
7	295	Vencedor
8	247	Campeão
8	223	Campeão
8	226	Campeão
8	230	Campeão
8	199	Campeão
8	200	Campeão
8	296	Vencedor
8	297	Vencedor
8	298	Vencedor
8	299	Vencedor
8	300	Vencedor
8	301	Vencedor
9	302	Campeão
9	303	Campeão
9	304	Campeão
9	305	Campeão
9	306	Campeão
9	307	Campeão
9	308	Campeão
9	309	Campeão
9	310	Campeão
9	311	Campeão
9	312	Campeão
9	313	Campeão
9	314	Campeão
9	315	Vencedor
9	316	Vencedor
9	317	Vencedor
9	318	Vencedor
9	319	Vencedor
9	320	Vencedor
9	321	Vencedor
9	322	Vencedor
9	323	Vencedor
9	324	Vencedor
9	325	Vencedor
9	326	Vencedor
9	327	Vencedor
9	328	Vencedor
10	329	Campeão
10	330	Campeão
10	331	Campeão
10	332	Campeão
10	333	Campeão
10	334	Campeão
10	335	Campeão
10	336	Campeão
10	337	Campeão
10	338	Campeão
10	339	Campeão
10	340	Campeão
10	341	Campeão
10	342	Campeão
10	343	Campeão
10	344	Campeão
10	345	Campeão
10	346	Campeão
10	347	Campeão
10	348	Campeão
10	349	Campeão
10	350	Campeão
10	351	Campeão
10	352	Campeão
10	353	Campeão
10	354	Campeão
10	355	Campeão
10	356	Campeão
10	357	Campeão
10	358	Campeão
10	359	Campeão
10	360	Campeão
10	361	Campeão
10	362	Vencedor
10	363	Vencedor
10	364	Vencedor
10	365	Vencedor
10	366	Vencedor
10	367	Vencedor
10	368	Vencedor
10	369	Vencedor
10	370	Vencedor
10	371	Vencedor
10	372	Vencedor
10	373	Vencedor
10	374	Vencedor
10	375	Vencedor
10	376	Vencedor
10	377	Vencedor
10	378	Vencedor
10	379	Vencedor
10	380	Vencedor
11	381	Campeão
11	382	Campeão
11	383	Campeão
11	384	Campeão
11	385	Vencedor
11	386	Vencedor
11	387	Vencedor
11	388	Vencedor
11	389	Vencedor
11	390	Vencedor
11	391	Vencedor
11	392	Vencedor
11	393	Vencedor
11	394	Vencedor
11	395	Vencedor
11	396	Vencedor
11	397	Vencedor
11	398	Vencedor
12	399	Campeão
12	280	Campeão
12	281	Campeão
12	249	Campeão
12	250	Campeão
12	248	Campeão
12	251	Campeão
12	252	Campeão
12	286	Campeão
12	287	Campeão
12	253	Campeão
12	288	Campeão
12	254	Campeão
12	255	Campeão
12	400	Campeão
12	401	Campeão
12	402	Campeão
12	403	Vencedor
12	404	Vencedor
12	405	Vencedor
12	406	Vencedor
12	407	Vencedor
13	408	Campeão
13	409	Campeão
13	355	Campeão
13	356	Campeão
13	357	Campeão
13	358	Campeão
13	359	Campeão
13	360	Campeão
13	361	Campeão
13	410	Vencedor
13	411	Vencedor
14	412	Campeão
14	222	Campeão
14	223	Campeão
14	224	Campeão
14	225	Campeão
14	226	Campeão
14	227	Campeão
14	228	Campeão
14	229	Campeão
14	230	Campeão
14	231	Campeão
14	199	Campeão
14	232	Campeão
14	233	Campeão
14	200	Campeão
14	413	Vencedor
15	414	Campeão
15	415	Campeão
15	416	Campeão
15	417	Campeão
15	418	Campeão
15	419	Campeão
15	420	Campeão
15	421	Campeão
15	71	Campeão
15	72	Campeão
15	73	Campeão
15	74	Campeão
15	422	Vencedor
15	423	Vencedor
15	424	Vencedor
15	425	Vencedor
15	426	Vencedor
16	427	Campeão
16	51	Campeão
16	52	Campeão
16	355	Campeão
16	55	Campeão
16	56	Campeão
16	62	Campeão
16	359	Campeão
16	195	Campeão
16	428	Campeão
16	429	Campeão
16	196	Campeão
16	430	Campeão
16	198	Campeão
16	431	Campeão
16	432	Campeão
16	433	Campeão
16	434	Campeão
16	435	Campeão
16	436	Campeão
16	201	Campeão
16	437	Vencedor
16	438	Vencedor
16	439	Vencedor
16	440	Vencedor
16	441	Vencedor
16	442	Vencedor
16	443	Vencedor
17	141	Campeão
17	147	Campeão
17	152	Campeão
17	444	Campeão
17	414	Campeão
17	18	Campeão
17	19	Campeão
17	195	Campeão
17	428	Campeão
17	429	Campeão
17	196	Campeão
17	430	Campeão
17	27	Campeão
17	198	Campeão
17	431	Campeão
17	433	Campeão
17	434	Campeão
17	435	Campeão
17	445	Vencedor
17	446	Vencedor
17	447	Vencedor
17	448	Vencedor
18	449	Campeão
18	450	Campeão
18	451	Campeão
18	306	Campeão
18	307	Campeão
18	308	Campeão
18	309	Campeão
18	310	Campeão
18	311	Campeão
18	312	Campeão
18	313	Campeão
18	314	Campeão
18	452	Vencedor
18	453	Vencedor
18	454	Vencedor
18	455	Vencedor
19	456	Campeão
19	457	Campeão
19	458	Campeão
19	459	Campeão
19	306	Campeão
19	307	Campeão
19	308	Campeão
19	309	Campeão
19	310	Campeão
19	311	Campeão
19	313	Campeão
19	314	Campeão
19	460	Campeão
19	461	Vencedor
19	462	Vencedor
19	463	Vencedor
19	464	Vencedor
19	465	Vencedor
19	466	Vencedor
20	273	Campeão
20	467	Campeão
20	468	Campeão
20	469	Campeão
20	470	Campeão
20	304	Campeão
20	471	Campeão
20	472	Campeão
20	305	Campeão
20	222	Campeão
20	223	Campeão
20	224	Campeão
20	225	Campeão
20	226	Campeão
20	227	Campeão
20	228	Campeão
20	229	Campeão
20	230	Campeão
20	231	Campeão
20	199	Campeão
20	232	Campeão
20	233	Campeão
20	200	Campeão
20	473	Vencedor
20	474	Vencedor
20	475	Vencedor
20	476	Vencedor
20	477	Vencedor
20	478	Vencedor
20	479	Vencedor
20	480	Vencedor
\.


--
-- TOC entry 5129 (class 0 OID 16400)
-- Dependencies: 225
-- Data for Name: jogador_posicao; Type: TABLE DATA; Schema: olho_no_lance; Owner: olho_admin
--

COPY olho_no_lance.jogador_posicao (id_jogador, posicao) FROM stdin;
1	Ponta-esquerda
1	Meia-atacante
2	Ponta-direita
3	Centroavante
4	Centroavante
5	Ponta-esquerda
6	Centroavante
7	Meia-central
8	Meia-central
9	Ponta-direita
10	Centroavante
8	Meia-atacante
11	Centroavante
12	Volante
12	Meio-campista
13	Ponta-direita
13	Ponta-esquerda
14	Meio-campista
14	Volante
14	Meia-direita
15	Centroavante
16	Ponta-direita
16	Ponta-esquerda
16	Centroavante
17	Lateral-direito
17	Ala-direito
18	Zagueiro
19	Goleiro
20	Goleiro
\.


--
-- TOC entry 5137 (class 0 OID 16547)
-- Dependencies: 233
-- Data for Name: premiacao_individual; Type: TABLE DATA; Schema: olho_no_lance; Owner: olho_admin
--

COPY olho_no_lance.premiacao_individual (id_conquista, nome_premio, data_premio) FROM stdin;
32	Rei da América	2011-12-31
33	Rei da América	2012-12-31
34	Prêmio Puskas	2011-12-31
35	Artilheiro da Champions League	2015-12-31
36	Artilheiro da Libertadores	2012-12-31
37	Artilheiro da Copa do Brasil	2010-12-31
38	Artilheiro do Campeonato Paulista	2012-12-31
39	Artilheiro da Copa do Rei	2015-12-31
40	Melhor Jogador da Ligue 1	2018-12-31
41	Melhor Jogador da Copa das Confederações	2013-12-31
77	Bola de Ouro	2009-12-31
78	Bola de Ouro	2010-12-31
79	Bola de Ouro	2011-12-31
80	Bola de Ouro	2012-12-31
81	Bola de Ouro	2015-12-31
82	Bola de Ouro	2019-12-31
83	Bola de Ouro	2021-12-31
84	Bola de Ouro	2023-12-31
85	Melhor Jogador do Mundo FIFA	2009-12-31
86	Melhor Jogador do Mundo FIFA	2019-12-31
87	Melhor Jogador do Mundo FIFA	2022-12-31
88	Melhor Jogador do Mundo FIFA	2023-12-31
89	Chuteira de Ouro Europeia	2010-12-31
90	Chuteira de Ouro Europeia	2012-12-31
91	Chuteira de Ouro Europeia	2013-12-31
92	Chuteira de Ouro Europeia	2017-12-31
93	Chuteira de Ouro Europeia	2018-12-31
94	Chuteira de Ouro Europeia	2019-12-31
95	Melhor Jogador da UEFA	2009-12-31
96	Melhor Jogador da UEFA	2011-12-31
97	Melhor Jogador da UEFA	2015-12-31
98	Golden Boy	2005-12-31
99	Melhor Jogador da Copa do Mundo	2014-12-31
100	Melhor Jogador da Copa do Mundo	2022-12-31
101	Artilheiro da Champions League	2009-12-31
102	Artilheiro da Champions League	2010-12-31
103	Artilheiro da Champions League	2011-12-31
104	Artilheiro da Champions League	2012-12-31
105	Artilheiro da Champions League	2015-12-31
106	Artilheiro da Champions League	2019-12-31
107	Artilheiro da La Liga	2010-12-31
108	Artilheiro da La Liga	2012-12-31
109	Artilheiro da La Liga	2013-12-31
110	Artilheiro da La Liga	2017-12-31
111	Artilheiro da La Liga	2018-12-31
112	Artilheiro da La Liga	2019-12-31
113	Artilheiro da La Liga	2020-12-31
114	Artilheiro da La Liga	2021-12-31
115	Artilheiro da Copa do Rei	2009-12-31
116	Artilheiro da Copa do Rei	2011-12-31
117	Artilheiro da Copa do Rei	2014-12-31
118	Artilheiro da Copa do Rei	2015-12-31
119	Artilheiro da Copa do Rei	2016-12-31
120	Artilheiro da Copa do Rei	2017-12-31
121	Artilheiro da Copa América	2021-12-31
122	MVP da MLS	2024-12-31
123	MVP da MLS	2025-12-31
124	Artilheiro da MLS	2025-12-31
125	Artilheiro da Leagues Cup	2023-12-31
126	Melhor Jogador da Leagues Cup	2023-12-31
127	Artilheiro do Mundial Sub-20	2005-12-31
162	Bola de Ouro	2008-12-31
163	Bola de Ouro	2013-12-31
164	Bola de Ouro	2014-12-31
165	Bola de Ouro	2016-12-31
166	Bola de Ouro	2017-12-31
167	Melhor Jogador do Mundo FIFA	2008-12-31
168	Melhor Jogador do Mundo FIFA	2016-12-31
169	Melhor Jogador do Mundo FIFA	2017-12-31
170	Melhor Jogador da UEFA	2014-12-31
171	Melhor Jogador da UEFA	2016-12-31
172	Melhor Jogador da UEFA	2017-12-31
173	Chuteira de Ouro Europeia	2008-12-31
174	Chuteira de Ouro Europeia	2011-12-31
175	Chuteira de Ouro Europeia	2014-12-31
176	Chuteira de Ouro Europeia	2015-12-31
177	Prêmio Puskas	2009-12-31
178	Artilheiro da Champions League	2008-12-31
179	Artilheiro da Champions League	2013-12-31
180	Artilheiro da Champions League	2014-12-31
181	Artilheiro da Champions League	2015-12-31
182	Artilheiro da Champions League	2016-12-31
183	Artilheiro da Champions League	2017-12-31
184	Artilheiro da Champions League	2018-12-31
185	Artilheiro da Premier League	2008-12-31
186	Artilheiro da La Liga	2011-12-31
187	Artilheiro da La Liga	2014-12-31
188	Artilheiro da La Liga	2015-12-31
189	Artilheiro da Serie A Italiana	2021-12-31
190	Artilheiro da Eurocopa	2021-12-31
191	Artilheiro do Campeonato Saudita	2024-12-31
192	Artilheiro do Campeonato Saudita	2025-12-31
204	Golden Boy	2017-12-31
205	Troféu Kopa	2018-12-31
206	Artilheiro da Ligue 1	2019-12-31
207	Artilheiro da Ligue 1	2020-12-31
208	Artilheiro da Ligue 1	2021-12-31
209	Artilheiro da Ligue 1	2022-12-31
210	Artilheiro da Ligue 1	2023-12-31
211	Artilheiro da Ligue 1	2024-12-31
212	Melhor Jogador da Ligue 1	2019-12-31
213	Melhor Jogador da Ligue 1	2021-12-31
214	Melhor Jogador da Ligue 1	2022-12-31
215	Melhor Jogador da Ligue 1	2023-12-31
216	Melhor Jogador da Ligue 1	2024-12-31
217	Melhor Jogador Jovem da Copa do Mundo	2018-12-31
218	Artilheiro da Copa do Mundo	2022-12-31
219	Artilheiro da Champions League	2024-12-31
220	Chuteira de Ouro Europeia	2025-12-31
221	Artilheiro da La Liga	2025-12-31
236	Melhor Jogador do Mundo FIFA	2024-12-31
237	Melhor Jogador da Champions League	2024-12-31
238	Melhor Jovem da Champions League	2022-12-31
239	Melhor Jogador da La Liga	2023-12-31
240	Melhor Jogador do Mundial de Clubes	2022-12-31
241	Melhor Jogador da Copa Intercontinental	2024-12-31
242	Artilheiro do Sul-Americano Sub-17	2017-12-31
257	Golden Boy	2020-12-31
258	Chuteira de Ouro Europeia	2023-12-31
259	Melhor Jogador da UEFA	2023-12-31
260	Artilheiro da Premier League	2023-12-31
261	Artilheiro da Premier League	2024-12-31
262	Artilheiro da Premier League	2026-12-31
263	Artilheiro da Champions League	2021-12-31
264	Artilheiro da Champions League	2023-12-31
265	Artilheiro do Mundial Sub-20	2019-12-31
266	Melhor Jogador da Premier League	2023-12-31
267	Melhor Jogador Norueguês	2020-12-31
268	Melhor Jogador Norueguês	2021-12-31
269	Melhor Jogador Norueguês	2022-12-31
270	Melhor Jogador Norueguês	2023-12-31
271	Melhor Jogador Norueguês	2024-12-31
272	Melhor Jogador Norueguês	2025-12-31
290	Melhor Jogador da Alemanha	2015-12-31
291	Melhor Jogador da Premier League	2020-12-31
292	Melhor Jogador da Premier League	2022-12-31
293	Jogador do Ano PFA	2020-12-31
294	Jogador do Ano PFA	2021-12-31
295	Artilheiro da Copa da Liga Inglesa	2016-12-31
296	Golden Boy	2023-12-31
297	Troféu Kopa	2023-12-31
298	Melhor Jogador da Bundesliga	2023-12-31
299	Melhor Jogador da La Liga	2024-12-31
300	Revelação da Bundesliga VDV	2021-12-31
301	Melhor Jogador VDV	2023-12-31
315	Melhor Jogador Africano	2017-12-31
316	Melhor Jogador Africano	2018-12-31
317	Prêmio Puskas	2018-12-31
318	Artilheiro da Premier League	2018-12-31
319	Artilheiro da Premier League	2019-12-31
320	Artilheiro da Premier League	2022-12-31
321	Artilheiro da Premier League	2025-12-31
322	Jogador do Ano PFA	2018-12-31
323	Jogador do Ano PFA	2022-12-31
324	Jogador do Ano PFA	2025-12-31
325	Melhor Jogador da Premier League	2018-12-31
326	Melhor Jogador da Premier League	2025-12-31
327	Melhor Jogador do Mundial de Clubes	2019-12-31
328	Melhor Jogador do Campeonato Suíço	2013-12-31
362	Melhor Jogador do Mundo FIFA	2020-12-31
363	Melhor Jogador do Mundo FIFA	2021-12-31
364	Melhor Jogador da UEFA	2020-12-31
365	Chuteira de Ouro Europeia	2021-12-31
366	Chuteira de Ouro Europeia	2022-12-31
367	Artilheiro da Bundesliga	2014-12-31
368	Artilheiro da Bundesliga	2016-12-31
369	Artilheiro da Bundesliga	2018-12-31
370	Artilheiro da Bundesliga	2019-12-31
371	Artilheiro da Bundesliga	2020-12-31
372	Artilheiro da Bundesliga	2021-12-31
373	Artilheiro da Bundesliga	2022-12-31
374	Artilheiro da Champions League	2020-12-31
375	Artilheiro da La Liga	2023-12-31
376	Troféu Gerd Muller	2021-12-31
377	Troféu Gerd Muller	2022-12-31
378	Melhor Jogador do Mundial de Clubes	2020-12-31
379	Melhor Jogador Alemão do Ano	2020-12-31
380	Melhor Jogador Alemão do Ano	2021-12-31
385	Chuteira de Ouro Europeia	2024-12-31
386	Chuteira de Ouro Europeia	2026-12-31
387	Artilheiro da Premier League	2016-12-31
388	Artilheiro da Premier League	2017-12-31
389	Artilheiro da Premier League	2021-12-31
390	Artilheiro da Bundesliga	2024-12-31
391	Artilheiro da Bundesliga	2025-12-31
392	Artilheiro da Bundesliga	2026-12-31
393	Artilheiro da Copa da Alemanha	2026-12-31
394	Artilheiro da Champions League	2024-12-31
395	Artilheiro da Copa do Mundo	2018-12-31
396	Artilheiro da Eurocopa	2024-12-31
397	Melhor Jogador Jovem PFA	2015-12-31
398	Líder de Assistências da Premier League	2021-12-31
403	Bola de Ouro	2024-12-31
404	Melhor Jogador da Champions League	2023-12-31
405	Melhor Jogador da Eurocopa	2024-12-31
406	Melhor Jogador da Liga das Nações	2023-12-31
407	Melhor Jogador do Mundial de Clubes	2023-12-31
410	Artilheiro da Champions League	2025-12-31
411	Artilheiro da Supercopa da Espanha	2026-12-31
413	Bola de Prata do Mundial Sub-20	2017-12-31
422	Artilheiro da Serie A Italiana	2024-12-31
423	Artilheiro da Serie A Italiana	2026-12-31
424	Melhor Jogador da Serie A Italiana	2024-12-31
425	Artilheiro da Copa América	2024-12-31
426	Artilheiro do Sul-Americano Sub-20	2017-12-31
437	Bola de Ouro	2025-12-31
438	Melhor Jogador do Mundo FIFA	2025-12-31
439	Melhor Jogador da Champions League	2025-12-31
440	Melhor Jogador da Ligue 1	2025-12-31
441	Melhor Jogador da Ligue 1	2026-12-31
442	Artilheiro da Ligue 1	2025-12-31
443	Revelação da Bundesliga VDV	2017-12-31
445	Melhor Jogador Marroquino	2021-12-31
446	Melhor Jogador Marroquino	2022-12-31
447	Melhor Jogador Jovem Africano	2018-12-31
448	Melhor Jogador Jovem Africano	2019-12-31
452	Melhor Jogador da UEFA	2019-12-31
453	Melhor Defensor da Champions League	2019-12-31
454	Jogador do Ano PFA	2019-12-31
455	Melhor Jogador da Premier League	2019-12-31
461	Troféu Yashin	2019-12-31
462	Melhor Goleiro do Mundo FIFA	2019-12-31
463	Melhor Goleiro da Champions League	2019-12-31
464	Melhor Goleiro da Copa América	2019-12-31
465	Luva de Ouro da Premier League	2019-12-31
466	Luva de Ouro da Premier League	2022-12-31
473	Troféu Yashin	2022-12-31
474	Melhor Goleiro do Mundo FIFA	2018-12-31
475	Luva de Ouro da Copa do Mundo	2018-12-31
476	Luva de Ouro da Premier League	2017-12-31
477	Troféu Zamora	2013-12-31
478	Troféu Zamora	2014-12-31
479	Troféu Zamora	2020-12-31
480	Melhor Goleiro da Champions League	2022-12-31
\.


--
-- TOC entry 5133 (class 0 OID 16471)
-- Dependencies: 229
-- Data for Name: registro_desempenho; Type: TABLE DATA; Schema: olho_no_lance; Owner: olho_admin
--

COPY olho_no_lance.registro_desempenho (id_jogador, numero_registro, data_registro) FROM stdin;
1	1	2025-06-01
2	1	2025-06-01
3	1	2025-06-01
4	1	2025-06-01
5	1	2025-06-01
6	1	2025-06-01
7	1	2025-06-01
8	1	2025-06-01
9	1	2025-06-01
10	1	2025-06-01
1	2	2025-07-01
2	2	2025-07-01
3	2	2025-07-01
4	2	2025-07-01
5	2	2025-07-01
6	2	2025-07-01
7	2	2025-07-01
8	2	2025-07-01
9	2	2025-07-01
10	2	2025-07-01
11	1	2026-06-01
11	2	2026-06-01
12	1	2026-06-01
12	2	2026-06-01
13	1	2026-06-01
13	2	2026-06-01
14	1	2026-06-01
14	2	2026-06-01
15	1	2026-06-01
15	2	2026-06-01
16	1	2026-06-01
16	2	2026-06-01
17	1	2026-06-01
17	2	2026-06-01
18	1	2026-06-01
18	2	2026-06-01
19	1	2026-06-01
19	2	2026-06-01
20	1	2026-06-01
20	2	2026-06-01
\.


--
-- TOC entry 5138 (class 0 OID 16560)
-- Dependencies: 234
-- Data for Name: titulo_coletivo; Type: TABLE DATA; Schema: olho_no_lance; Owner: olho_admin
--

COPY olho_no_lance.titulo_coletivo (id_conquista, nome_titulo, data_titulo, id_clube) FROM stdin;
1	Campeonato Paulista	2010-12-31	1
2	Campeonato Paulista	2011-12-31	1
3	Campeonato Paulista	2012-12-31	1
4	Copa do Brasil	2010-12-31	1
5	Libertadores	2011-12-31	1
6	Recopa Sul-Americana	2012-12-31	1
7	Champions League	2015-12-31	2
8	La Liga	2015-12-31	2
9	La Liga	2016-12-31	2
10	Copa do Rei	2015-12-31	2
11	Copa do Rei	2016-12-31	2
12	Copa do Rei	2017-12-31	2
13	Supercopa da Espanha	2013-12-31	2
14	Mundial de Clubes	2015-12-31	2
15	Ligue 1	2018-12-31	6
16	Ligue 1	2019-12-31	6
17	Ligue 1	2020-12-31	6
18	Ligue 1	2022-12-31	6
19	Ligue 1	2023-12-31	6
20	Copa da França	2018-12-31	6
21	Copa da França	2020-12-31	6
22	Copa da França	2021-12-31	6
23	Copa da Liga Francesa	2018-12-31	6
24	Copa da Liga Francesa	2020-12-31	6
25	Supercopa da França	2018-12-31	6
26	Supercopa da França	2020-12-31	6
27	Supercopa da França	2022-12-31	6
28	Campeonato Saudita	2024-12-31	23
29	Copa das Confederações	2013-12-31	34
30	Ouro Olímpico	2016-12-31	34
31	Sul-Americano Sub-20	2011-12-31	34
42	Champions League	2006-12-31	2
43	Champions League	2009-12-31	2
44	Champions League	2011-12-31	2
45	La Liga	2005-12-31	2
46	La Liga	2006-12-31	2
47	La Liga	2009-12-31	2
48	La Liga	2010-12-31	2
49	La Liga	2011-12-31	2
50	La Liga	2013-12-31	2
51	La Liga	2018-12-31	2
52	La Liga	2019-12-31	2
53	Copa do Rei	2009-12-31	2
54	Copa do Rei	2012-12-31	2
55	Copa do Rei	2018-12-31	2
56	Copa do Rei	2021-12-31	2
57	Supercopa da Espanha	2006-12-31	2
58	Supercopa da Espanha	2009-12-31	2
59	Supercopa da Espanha	2010-12-31	2
60	Supercopa da Espanha	2011-12-31	2
61	Supercopa da Espanha	2016-12-31	2
62	Supercopa da Espanha	2018-12-31	2
63	Mundial de Clubes	2009-12-31	2
64	Mundial de Clubes	2011-12-31	2
65	Supercopa da UEFA	2009-12-31	2
66	Supercopa da UEFA	2011-12-31	2
67	Supercopa da UEFA	2015-12-31	2
68	Leagues Cup	2023-12-31	10
69	Supporters Shield	2024-12-31	10
70	MLS Cup	2025-12-31	10
71	Copa do Mundo	2022-12-31	33
72	Copa América	2021-12-31	33
73	Copa América	2024-12-31	33
74	Finalissima	2022-12-31	33
75	Ouro Olímpico	2008-12-31	33
76	Mundial Sub-20	2005-12-31	33
128	Supercopa de Portugal	2002-12-31	37
129	Champions League	2008-12-31	8
130	Premier League	2007-12-31	8
131	Premier League	2008-12-31	8
132	Premier League	2009-12-31	8
133	Copa da Inglaterra	2004-12-31	8
134	Copa da Liga Inglesa	2006-12-31	8
135	Copa da Liga Inglesa	2009-12-31	8
136	Supercopa da Inglaterra	2007-12-31	8
137	Mundial de Clubes	2008-12-31	8
138	Champions League	2014-12-31	3
139	Champions League	2016-12-31	3
140	Champions League	2017-12-31	3
141	Champions League	2018-12-31	3
142	La Liga	2012-12-31	3
143	La Liga	2017-12-31	3
144	Copa do Rei	2011-12-31	3
145	Copa do Rei	2014-12-31	3
146	Supercopa da Espanha	2012-12-31	3
147	Supercopa da Espanha	2017-12-31	3
148	Supercopa da UEFA	2014-12-31	3
149	Supercopa da UEFA	2017-12-31	3
150	Mundial de Clubes	2014-12-31	3
151	Mundial de Clubes	2016-12-31	3
152	Mundial de Clubes	2017-12-31	3
153	Serie A Italiana	2019-12-31	28
154	Serie A Italiana	2020-12-31	28
155	Copa da Itália	2021-12-31	28
156	Supercopa da Itália	2018-12-31	28
157	Supercopa da Itália	2020-12-31	28
158	Copa dos Campeões Árabes	2023-12-31	9
159	Eurocopa	2016-12-31	36
160	Liga das Nações	2019-12-31	36
161	Liga das Nações	2025-12-31	36
193	Ligue 1	2017-12-31	30
194	Copa Gambardella Sub-19	2016-12-31	30
195	Ligue 1	2024-12-31	6
196	Copa da França	2024-12-31	6
197	Supercopa da França	2019-12-31	6
198	Supercopa da França	2023-12-31	6
199	Supercopa da UEFA	2024-12-31	3
200	Copa Intercontinental FIFA	2024-12-31	3
201	Copa do Mundo	2018-12-31	35
202	Liga das Nações	2021-12-31	35
203	Eurocopa Sub-19	2016-12-31	35
222	Champions League	2022-12-31	3
223	Champions League	2024-12-31	3
224	La Liga	2020-12-31	3
225	La Liga	2022-12-31	3
226	La Liga	2024-12-31	3
227	Copa do Rei	2023-12-31	3
228	Supercopa da Espanha	2020-12-31	3
229	Supercopa da Espanha	2022-12-31	3
230	Supercopa da Espanha	2024-12-31	3
231	Supercopa da UEFA	2022-12-31	3
232	Mundial de Clubes	2018-12-31	3
233	Mundial de Clubes	2022-12-31	3
234	Sul-Americano Sub-15	2015-12-31	34
235	Sul-Americano Sub-17	2017-12-31	34
243	Campeonato Austríaco	2019-12-31	32
244	Campeonato Austríaco	2020-12-31	32
245	Copa da Áustria	2019-12-31	32
246	Copa da Áustria	2020-12-31	32
247	Copa da Alemanha	2021-12-31	25
248	Champions League	2023-12-31	4
249	Premier League	2023-12-31	4
250	Premier League	2024-12-31	4
251	Copa da Inglaterra	2023-12-31	4
252	Copa da Inglaterra	2026-12-31	4
253	Copa da Liga Inglesa	2026-12-31	4
254	Supercopa da UEFA	2023-12-31	4
255	Mundial de Clubes	2023-12-31	4
256	Supercopa da Inglaterra	2024-12-31	4
273	Campeonato Belga	2011-12-31	27
274	Copa da Bélgica	2009-12-31	27
275	Supercopa da Bélgica	2011-12-31	27
276	Copa da Alemanha	2015-12-31	38
277	Supercopa da Alemanha	2015-12-31	38
278	Premier League	2018-12-31	4
279	Premier League	2019-12-31	4
280	Premier League	2021-12-31	4
281	Premier League	2022-12-31	4
282	Copa da Inglaterra	2019-12-31	4
283	Copa da Liga Inglesa	2016-12-31	4
284	Copa da Liga Inglesa	2018-12-31	4
285	Copa da Liga Inglesa	2019-12-31	4
286	Copa da Liga Inglesa	2020-12-31	4
287	Copa da Liga Inglesa	2021-12-31	4
288	Supercopa da Inglaterra	2019-12-31	4
289	Supercopa da Itália	2025-12-31	31
302	Campeonato Suíço	2013-12-31	24
303	Campeonato Suíço	2014-12-31	24
304	Premier League	2015-12-31	26
305	Copa da Liga Inglesa	2015-12-31	26
306	Champions League	2019-12-31	5
307	Premier League	2020-12-31	5
308	Premier League	2025-12-31	5
309	Copa da Inglaterra	2022-12-31	5
310	Copa da Liga Inglesa	2022-12-31	5
311	Copa da Liga Inglesa	2024-12-31	5
312	Supercopa da Inglaterra	2022-12-31	5
313	Supercopa da UEFA	2019-12-31	5
314	Mundial de Clubes	2019-12-31	5
329	Campeonato Polonês	2010-12-31	29
330	Copa da Polônia	2009-12-31	29
331	Supercopa da Polônia	2009-12-31	29
332	Bundesliga	2011-12-31	25
333	Bundesliga	2012-12-31	25
334	Copa da Alemanha	2012-12-31	25
335	Supercopa da Alemanha	2013-12-31	25
336	Bundesliga	2015-12-31	7
337	Bundesliga	2016-12-31	7
338	Bundesliga	2017-12-31	7
339	Bundesliga	2018-12-31	7
340	Bundesliga	2019-12-31	7
341	Bundesliga	2020-12-31	7
342	Bundesliga	2021-12-31	7
343	Bundesliga	2022-12-31	7
344	Copa da Alemanha	2016-12-31	7
345	Copa da Alemanha	2019-12-31	7
346	Copa da Alemanha	2020-12-31	7
347	Supercopa da Alemanha	2016-12-31	7
348	Supercopa da Alemanha	2017-12-31	7
349	Supercopa da Alemanha	2018-12-31	7
350	Supercopa da Alemanha	2020-12-31	7
351	Supercopa da Alemanha	2021-12-31	7
352	Champions League	2020-12-31	7
353	Supercopa da UEFA	2020-12-31	7
354	Mundial de Clubes	2020-12-31	7
355	La Liga	2023-12-31	2
356	La Liga	2025-12-31	2
357	La Liga	2026-12-31	2
358	Copa do Rei	2025-12-31	2
359	Supercopa da Espanha	2023-12-31	2
360	Supercopa da Espanha	2025-12-31	2
361	Supercopa da Espanha	2026-12-31	2
381	Bundesliga	2025-12-31	7
382	Bundesliga	2026-12-31	7
383	Copa da Alemanha	2026-12-31	7
384	Supercopa da Alemanha	2025-12-31	7
399	Supercopa da UEFA	2018-12-31	39
400	Eurocopa	2024-12-31	43
401	Liga das Nações	2023-12-31	43
402	Eurocopa Sub-19	2015-12-31	43
408	Copa de Portugal	2019-12-31	37
409	Copa da Liga Portuguesa	2019-12-31	37
412	Campeonato Uruguaio	2016-12-31	42
414	Serie A Italiana	2021-12-31	41
415	Serie A Italiana	2024-12-31	41
416	Serie A Italiana	2026-12-31	41
417	Copa da Itália	2022-12-31	41
418	Copa da Itália	2023-12-31	41
419	Supercopa da Itália	2021-12-31	41
420	Supercopa da Itália	2022-12-31	41
421	Supercopa da Itália	2023-12-31	41
427	Copa da Alemanha	2017-12-31	25
428	Ligue 1	2025-12-31	6
429	Ligue 1	2026-12-31	6
430	Copa da França	2025-12-31	6
431	Supercopa da França	2024-12-31	6
432	Supercopa da França	2025-12-31	6
433	Champions League	2025-12-31	6
434	Champions League	2026-12-31	6
435	Supercopa da UEFA	2025-12-31	6
436	Copa Intercontinental FIFA	2025-12-31	6
444	Supercopa da Alemanha	2019-12-31	25
449	Campeonato Escocês	2014-12-31	40
450	Campeonato Escocês	2015-12-31	40
451	Copa da Liga Escocesa	2015-12-31	40
456	Campeonato Gaúcho	2013-12-31	19
457	Campeonato Gaúcho	2014-12-31	19
458	Campeonato Gaúcho	2015-12-31	19
459	Campeonato Gaúcho	2016-12-31	19
460	Copa América	2019-12-31	34
467	La Liga	2014-12-31	39
468	Copa do Rei	2013-12-31	39
469	Europa League	2012-12-31	39
470	Supercopa da UEFA	2012-12-31	39
471	Premier League	2017-12-31	26
472	Copa da Inglaterra	2018-12-31	26
\.


--
-- TOC entry 5132 (class 0 OID 16443)
-- Dependencies: 228
-- Data for Name: transferencia; Type: TABLE DATA; Schema: olho_no_lance; Owner: olho_admin
--

COPY olho_no_lance.transferencia (id_transferencia, valor_transferencia, data_transferencia, id_jogador, id_clube_origem, id_clube_destino) FROM stdin;
1	0.00	2025-01-01	1	6	1
2	0.00	2023-07-01	2	6	10
3	0.00	2023-01-01	3	8	9
4	0.00	2024-07-01	4	6	3
5	45000000.00	2018-07-01	5	2	3
6	60000000.00	2022-07-01	6	7	4
7	50000000.00	2015-07-01	7	8	4
8	100000000.00	2023-07-01	8	7	3
9	42000000.00	2017-07-01	9	2	5
10	45000000.00	2022-07-01	10	7	2
\.


--
-- TOC entry 4947 (class 2606 OID 16503)
-- Name: avaliacao avaliacao_pkey; Type: CONSTRAINT; Schema: olho_no_lance; Owner: olho_admin
--

ALTER TABLE ONLY olho_no_lance.avaliacao
    ADD CONSTRAINT avaliacao_pkey PRIMARY KEY (id_jogador, numero_registro);


--
-- TOC entry 4939 (class 2606 OID 16419)
-- Name: clube clube_pkey; Type: CONSTRAINT; Schema: olho_no_lance; Owner: olho_admin
--

ALTER TABLE ONLY olho_no_lance.clube
    ADD CONSTRAINT clube_pkey PRIMARY KEY (id_clube);


--
-- TOC entry 4951 (class 2606 OID 16546)
-- Name: conquista conquista_pkey; Type: CONSTRAINT; Schema: olho_no_lance; Owner: olho_admin
--

ALTER TABLE ONLY olho_no_lance.conquista
    ADD CONSTRAINT conquista_pkey PRIMARY KEY (id_conquista);


--
-- TOC entry 4941 (class 2606 OID 16432)
-- Name: contrato contrato_pkey; Type: CONSTRAINT; Schema: olho_no_lance; Owner: olho_admin
--

ALTER TABLE ONLY olho_no_lance.contrato
    ADD CONSTRAINT contrato_pkey PRIMARY KEY (id_contrato);


--
-- TOC entry 4949 (class 2606 OID 16529)
-- Name: estatistica estatistica_pkey; Type: CONSTRAINT; Schema: olho_no_lance; Owner: olho_admin
--

ALTER TABLE ONLY olho_no_lance.estatistica
    ADD CONSTRAINT estatistica_pkey PRIMARY KEY (id_jogador, numero_registro);


--
-- TOC entry 4957 (class 2606 OID 16586)
-- Name: jogador_conquista jogador_conquista_pkey; Type: CONSTRAINT; Schema: olho_no_lance; Owner: olho_admin
--

ALTER TABLE ONLY olho_no_lance.jogador_conquista
    ADD CONSTRAINT jogador_conquista_pkey PRIMARY KEY (id_jogador, id_conquista);


--
-- TOC entry 4935 (class 2606 OID 16399)
-- Name: jogador jogador_pkey; Type: CONSTRAINT; Schema: olho_no_lance; Owner: olho_admin
--

ALTER TABLE ONLY olho_no_lance.jogador
    ADD CONSTRAINT jogador_pkey PRIMARY KEY (id_jogador);


--
-- TOC entry 4937 (class 2606 OID 16406)
-- Name: jogador_posicao jogador_posicao_pkey; Type: CONSTRAINT; Schema: olho_no_lance; Owner: olho_admin
--

ALTER TABLE ONLY olho_no_lance.jogador_posicao
    ADD CONSTRAINT jogador_posicao_pkey PRIMARY KEY (id_jogador, posicao);


--
-- TOC entry 4953 (class 2606 OID 16554)
-- Name: premiacao_individual premiacao_individual_pkey; Type: CONSTRAINT; Schema: olho_no_lance; Owner: olho_admin
--

ALTER TABLE ONLY olho_no_lance.premiacao_individual
    ADD CONSTRAINT premiacao_individual_pkey PRIMARY KEY (id_conquista);


--
-- TOC entry 4945 (class 2606 OID 16479)
-- Name: registro_desempenho registro_desempenho_pkey; Type: CONSTRAINT; Schema: olho_no_lance; Owner: olho_admin
--

ALTER TABLE ONLY olho_no_lance.registro_desempenho
    ADD CONSTRAINT registro_desempenho_pkey PRIMARY KEY (id_jogador, numero_registro);


--
-- TOC entry 4955 (class 2606 OID 16568)
-- Name: titulo_coletivo titulo_coletivo_pkey; Type: CONSTRAINT; Schema: olho_no_lance; Owner: olho_admin
--

ALTER TABLE ONLY olho_no_lance.titulo_coletivo
    ADD CONSTRAINT titulo_coletivo_pkey PRIMARY KEY (id_conquista);


--
-- TOC entry 4943 (class 2606 OID 16455)
-- Name: transferencia transferencia_pkey; Type: CONSTRAINT; Schema: olho_no_lance; Owner: olho_admin
--

ALTER TABLE ONLY olho_no_lance.transferencia
    ADD CONSTRAINT transferencia_pkey PRIMARY KEY (id_transferencia);


--
-- TOC entry 4975 (class 2620 OID 16601)
-- Name: avaliacao ct_avaliacao_tipo; Type: TRIGGER; Schema: olho_no_lance; Owner: olho_admin
--

CREATE CONSTRAINT TRIGGER ct_avaliacao_tipo AFTER INSERT OR DELETE OR UPDATE ON olho_no_lance.avaliacao DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION olho_no_lance.verificar_tipo_registro();


--
-- TOC entry 4977 (class 2620 OID 16605)
-- Name: conquista ct_conquista_tipo; Type: TRIGGER; Schema: olho_no_lance; Owner: olho_admin
--

CREATE CONSTRAINT TRIGGER ct_conquista_tipo AFTER INSERT OR DELETE OR UPDATE ON olho_no_lance.conquista DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION olho_no_lance.verificar_tipo_conquista();


--
-- TOC entry 4976 (class 2620 OID 16603)
-- Name: estatistica ct_estatistica_tipo; Type: TRIGGER; Schema: olho_no_lance; Owner: olho_admin
--

CREATE CONSTRAINT TRIGGER ct_estatistica_tipo AFTER INSERT OR DELETE OR UPDATE ON olho_no_lance.estatistica DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION olho_no_lance.verificar_tipo_registro();


--
-- TOC entry 4978 (class 2620 OID 16607)
-- Name: premiacao_individual ct_premiacao_tipo; Type: TRIGGER; Schema: olho_no_lance; Owner: olho_admin
--

CREATE CONSTRAINT TRIGGER ct_premiacao_tipo AFTER INSERT OR DELETE OR UPDATE ON olho_no_lance.premiacao_individual DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION olho_no_lance.verificar_tipo_conquista();


--
-- TOC entry 4974 (class 2620 OID 16599)
-- Name: registro_desempenho ct_registro_tipo; Type: TRIGGER; Schema: olho_no_lance; Owner: olho_admin
--

CREATE CONSTRAINT TRIGGER ct_registro_tipo AFTER INSERT OR DELETE OR UPDATE ON olho_no_lance.registro_desempenho DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION olho_no_lance.verificar_tipo_registro();


--
-- TOC entry 4979 (class 2620 OID 16609)
-- Name: titulo_coletivo ct_titulo_tipo; Type: TRIGGER; Schema: olho_no_lance; Owner: olho_admin
--

CREATE CONSTRAINT TRIGGER ct_titulo_tipo AFTER INSERT OR DELETE OR UPDATE ON olho_no_lance.titulo_coletivo DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION olho_no_lance.verificar_tipo_conquista();


--
-- TOC entry 4973 (class 2620 OID 16618)
-- Name: transferencia trg_validar_data_transferencia; Type: TRIGGER; Schema: olho_no_lance; Owner: olho_admin
--

CREATE TRIGGER trg_validar_data_transferencia BEFORE INSERT OR UPDATE ON olho_no_lance.transferencia FOR EACH ROW EXECUTE FUNCTION olho_no_lance.validar_data_transferencia();


--
-- TOC entry 4965 (class 2606 OID 16504)
-- Name: avaliacao avaliacao_id_jogador_numero_registro_fkey; Type: FK CONSTRAINT; Schema: olho_no_lance; Owner: olho_admin
--

ALTER TABLE ONLY olho_no_lance.avaliacao
    ADD CONSTRAINT avaliacao_id_jogador_numero_registro_fkey FOREIGN KEY (id_jogador, numero_registro) REFERENCES olho_no_lance.registro_desempenho(id_jogador, numero_registro);


--
-- TOC entry 4959 (class 2606 OID 16438)
-- Name: contrato contrato_id_clube_fkey; Type: FK CONSTRAINT; Schema: olho_no_lance; Owner: olho_admin
--

ALTER TABLE ONLY olho_no_lance.contrato
    ADD CONSTRAINT contrato_id_clube_fkey FOREIGN KEY (id_clube) REFERENCES olho_no_lance.clube(id_clube);


--
-- TOC entry 4960 (class 2606 OID 16433)
-- Name: contrato contrato_id_jogador_fkey; Type: FK CONSTRAINT; Schema: olho_no_lance; Owner: olho_admin
--

ALTER TABLE ONLY olho_no_lance.contrato
    ADD CONSTRAINT contrato_id_jogador_fkey FOREIGN KEY (id_jogador) REFERENCES olho_no_lance.jogador(id_jogador);


--
-- TOC entry 4966 (class 2606 OID 16530)
-- Name: estatistica estatistica_id_clube_fkey; Type: FK CONSTRAINT; Schema: olho_no_lance; Owner: olho_admin
--

ALTER TABLE ONLY olho_no_lance.estatistica
    ADD CONSTRAINT estatistica_id_clube_fkey FOREIGN KEY (id_clube) REFERENCES olho_no_lance.clube(id_clube);


--
-- TOC entry 4967 (class 2606 OID 16535)
-- Name: estatistica estatistica_id_jogador_numero_registro_fkey; Type: FK CONSTRAINT; Schema: olho_no_lance; Owner: olho_admin
--

ALTER TABLE ONLY olho_no_lance.estatistica
    ADD CONSTRAINT estatistica_id_jogador_numero_registro_fkey FOREIGN KEY (id_jogador, numero_registro) REFERENCES olho_no_lance.registro_desempenho(id_jogador, numero_registro);


--
-- TOC entry 4971 (class 2606 OID 16592)
-- Name: jogador_conquista jogador_conquista_id_conquista_fkey; Type: FK CONSTRAINT; Schema: olho_no_lance; Owner: olho_admin
--

ALTER TABLE ONLY olho_no_lance.jogador_conquista
    ADD CONSTRAINT jogador_conquista_id_conquista_fkey FOREIGN KEY (id_conquista) REFERENCES olho_no_lance.conquista(id_conquista);


--
-- TOC entry 4972 (class 2606 OID 16587)
-- Name: jogador_conquista jogador_conquista_id_jogador_fkey; Type: FK CONSTRAINT; Schema: olho_no_lance; Owner: olho_admin
--

ALTER TABLE ONLY olho_no_lance.jogador_conquista
    ADD CONSTRAINT jogador_conquista_id_jogador_fkey FOREIGN KEY (id_jogador) REFERENCES olho_no_lance.jogador(id_jogador);


--
-- TOC entry 4958 (class 2606 OID 16407)
-- Name: jogador_posicao jogador_posicao_id_jogador_fkey; Type: FK CONSTRAINT; Schema: olho_no_lance; Owner: olho_admin
--

ALTER TABLE ONLY olho_no_lance.jogador_posicao
    ADD CONSTRAINT jogador_posicao_id_jogador_fkey FOREIGN KEY (id_jogador) REFERENCES olho_no_lance.jogador(id_jogador);


--
-- TOC entry 4968 (class 2606 OID 16555)
-- Name: premiacao_individual premiacao_individual_id_conquista_fkey; Type: FK CONSTRAINT; Schema: olho_no_lance; Owner: olho_admin
--

ALTER TABLE ONLY olho_no_lance.premiacao_individual
    ADD CONSTRAINT premiacao_individual_id_conquista_fkey FOREIGN KEY (id_conquista) REFERENCES olho_no_lance.conquista(id_conquista);


--
-- TOC entry 4964 (class 2606 OID 16480)
-- Name: registro_desempenho registro_desempenho_id_jogador_fkey; Type: FK CONSTRAINT; Schema: olho_no_lance; Owner: olho_admin
--

ALTER TABLE ONLY olho_no_lance.registro_desempenho
    ADD CONSTRAINT registro_desempenho_id_jogador_fkey FOREIGN KEY (id_jogador) REFERENCES olho_no_lance.jogador(id_jogador);


--
-- TOC entry 4969 (class 2606 OID 16574)
-- Name: titulo_coletivo titulo_coletivo_id_clube_fkey; Type: FK CONSTRAINT; Schema: olho_no_lance; Owner: olho_admin
--

ALTER TABLE ONLY olho_no_lance.titulo_coletivo
    ADD CONSTRAINT titulo_coletivo_id_clube_fkey FOREIGN KEY (id_clube) REFERENCES olho_no_lance.clube(id_clube);


--
-- TOC entry 4970 (class 2606 OID 16569)
-- Name: titulo_coletivo titulo_coletivo_id_conquista_fkey; Type: FK CONSTRAINT; Schema: olho_no_lance; Owner: olho_admin
--

ALTER TABLE ONLY olho_no_lance.titulo_coletivo
    ADD CONSTRAINT titulo_coletivo_id_conquista_fkey FOREIGN KEY (id_conquista) REFERENCES olho_no_lance.conquista(id_conquista);


--
-- TOC entry 4961 (class 2606 OID 16466)
-- Name: transferencia transferencia_id_clube_destino_fkey; Type: FK CONSTRAINT; Schema: olho_no_lance; Owner: olho_admin
--

ALTER TABLE ONLY olho_no_lance.transferencia
    ADD CONSTRAINT transferencia_id_clube_destino_fkey FOREIGN KEY (id_clube_destino) REFERENCES olho_no_lance.clube(id_clube);


--
-- TOC entry 4962 (class 2606 OID 16461)
-- Name: transferencia transferencia_id_clube_origem_fkey; Type: FK CONSTRAINT; Schema: olho_no_lance; Owner: olho_admin
--

ALTER TABLE ONLY olho_no_lance.transferencia
    ADD CONSTRAINT transferencia_id_clube_origem_fkey FOREIGN KEY (id_clube_origem) REFERENCES olho_no_lance.clube(id_clube);


--
-- TOC entry 4963 (class 2606 OID 16456)
-- Name: transferencia transferencia_id_jogador_fkey; Type: FK CONSTRAINT; Schema: olho_no_lance; Owner: olho_admin
--

ALTER TABLE ONLY olho_no_lance.transferencia
    ADD CONSTRAINT transferencia_id_jogador_fkey FOREIGN KEY (id_jogador) REFERENCES olho_no_lance.jogador(id_jogador);


--
-- TOC entry 5145 (class 0 OID 0)
-- Dependencies: 6
-- Name: SCHEMA olho_no_lance; Type: ACL; Schema: -; Owner: olho_admin
--

GRANT USAGE ON SCHEMA olho_no_lance TO olho_leitura;


--
-- TOC entry 5146 (class 0 OID 0)
-- Dependencies: 238
-- Name: PROCEDURE atualizar_valor_mercado(IN p_id_jogador integer, IN p_novo_valor numeric); Type: ACL; Schema: olho_no_lance; Owner: olho_admin
--

REVOKE ALL ON PROCEDURE olho_no_lance.atualizar_valor_mercado(IN p_id_jogador integer, IN p_novo_valor numeric) FROM PUBLIC;


--
-- TOC entry 5147 (class 0 OID 0)
-- Dependencies: 237
-- Name: FUNCTION validar_data_transferencia(); Type: ACL; Schema: olho_no_lance; Owner: olho_admin
--

REVOKE ALL ON FUNCTION olho_no_lance.validar_data_transferencia() FROM PUBLIC;


--
-- TOC entry 5148 (class 0 OID 0)
-- Dependencies: 251
-- Name: FUNCTION verificar_tipo_conquista(); Type: ACL; Schema: olho_no_lance; Owner: olho_admin
--

REVOKE ALL ON FUNCTION olho_no_lance.verificar_tipo_conquista() FROM PUBLIC;


--
-- TOC entry 5149 (class 0 OID 0)
-- Dependencies: 250
-- Name: FUNCTION verificar_tipo_registro(); Type: ACL; Schema: olho_no_lance; Owner: olho_admin
--

REVOKE ALL ON FUNCTION olho_no_lance.verificar_tipo_registro() FROM PUBLIC;


--
-- TOC entry 5150 (class 0 OID 0)
-- Dependencies: 230
-- Name: TABLE avaliacao; Type: ACL; Schema: olho_no_lance; Owner: olho_admin
--

GRANT SELECT ON TABLE olho_no_lance.avaliacao TO olho_leitura;


--
-- TOC entry 5151 (class 0 OID 0)
-- Dependencies: 226
-- Name: TABLE clube; Type: ACL; Schema: olho_no_lance; Owner: olho_admin
--

GRANT SELECT ON TABLE olho_no_lance.clube TO olho_leitura;


--
-- TOC entry 5152 (class 0 OID 0)
-- Dependencies: 232
-- Name: TABLE conquista; Type: ACL; Schema: olho_no_lance; Owner: olho_admin
--

GRANT SELECT ON TABLE olho_no_lance.conquista TO olho_leitura;


--
-- TOC entry 5153 (class 0 OID 0)
-- Dependencies: 227
-- Name: TABLE contrato; Type: ACL; Schema: olho_no_lance; Owner: olho_admin
--

GRANT SELECT ON TABLE olho_no_lance.contrato TO olho_leitura;


--
-- TOC entry 5154 (class 0 OID 0)
-- Dependencies: 231
-- Name: TABLE estatistica; Type: ACL; Schema: olho_no_lance; Owner: olho_admin
--

GRANT SELECT ON TABLE olho_no_lance.estatistica TO olho_leitura;


--
-- TOC entry 5155 (class 0 OID 0)
-- Dependencies: 224
-- Name: TABLE jogador; Type: ACL; Schema: olho_no_lance; Owner: olho_admin
--

GRANT SELECT ON TABLE olho_no_lance.jogador TO olho_leitura;


--
-- TOC entry 5156 (class 0 OID 0)
-- Dependencies: 235
-- Name: TABLE jogador_conquista; Type: ACL; Schema: olho_no_lance; Owner: olho_admin
--

GRANT SELECT ON TABLE olho_no_lance.jogador_conquista TO olho_leitura;


--
-- TOC entry 5157 (class 0 OID 0)
-- Dependencies: 225
-- Name: TABLE jogador_posicao; Type: ACL; Schema: olho_no_lance; Owner: olho_admin
--

GRANT SELECT ON TABLE olho_no_lance.jogador_posicao TO olho_leitura;


--
-- TOC entry 5158 (class 0 OID 0)
-- Dependencies: 233
-- Name: TABLE premiacao_individual; Type: ACL; Schema: olho_no_lance; Owner: olho_admin
--

GRANT SELECT ON TABLE olho_no_lance.premiacao_individual TO olho_leitura;


--
-- TOC entry 5159 (class 0 OID 0)
-- Dependencies: 229
-- Name: TABLE registro_desempenho; Type: ACL; Schema: olho_no_lance; Owner: olho_admin
--

GRANT SELECT ON TABLE olho_no_lance.registro_desempenho TO olho_leitura;


--
-- TOC entry 5160 (class 0 OID 0)
-- Dependencies: 234
-- Name: TABLE titulo_coletivo; Type: ACL; Schema: olho_no_lance; Owner: olho_admin
--

GRANT SELECT ON TABLE olho_no_lance.titulo_coletivo TO olho_leitura;


--
-- TOC entry 5161 (class 0 OID 0)
-- Dependencies: 228
-- Name: TABLE transferencia; Type: ACL; Schema: olho_no_lance; Owner: olho_admin
--

GRANT SELECT ON TABLE olho_no_lance.transferencia TO olho_leitura;


--
-- TOC entry 5162 (class 0 OID 0)
-- Dependencies: 236
-- Name: TABLE vw_ficha_jogador; Type: ACL; Schema: olho_no_lance; Owner: olho_admin
--

GRANT SELECT ON TABLE olho_no_lance.vw_ficha_jogador TO olho_leitura;


--
-- TOC entry 2108 (class 826 OID 16621)
-- Name: DEFAULT PRIVILEGES FOR TABLES; Type: DEFAULT ACL; Schema: olho_no_lance; Owner: olho_admin
--

ALTER DEFAULT PRIVILEGES FOR ROLE olho_admin IN SCHEMA olho_no_lance GRANT SELECT ON TABLES TO olho_leitura;


--
-- TOC entry 2109 (class 826 OID 16622)
-- Name: DEFAULT PRIVILEGES FOR FUNCTIONS; Type: DEFAULT ACL; Schema: -; Owner: olho_admin
--

ALTER DEFAULT PRIVILEGES FOR ROLE olho_admin REVOKE ALL ON FUNCTIONS FROM PUBLIC;


-- Completed on 2026-12-09 16:12:38

--
-- PostgreSQL database dump complete
--

\unrestrict 5jaDq32cIrfcmjd8m1QiUvyIXuzNh91tcrSfRecC9LiDW44CRwcwoJsoSPE3Qzu


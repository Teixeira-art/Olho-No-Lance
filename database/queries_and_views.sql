-- OLHO NO LANCE | ETAPA 6 - Consultas e visão
-- Executar após a Etapa 5, no mesmo banco PostgreSQL.

BEGIN;

SET LOCAL search_path TO olho_no_lance, pg_catalog;

-- 1. Jogadores, posições e vínculos vigentes na data da consulta.
-- LEFT JOIN; mantém jogadores sem posição cadastrada ou contrato vigente.
SELECT j.id_jogador, concat_ws(' ', j.primeiro_nome, j.nome_do_meio, j.ultimo_nome) AS jogador,
       p.posicao, c.nome AS clube, ct.data_termino, j.valor_mercado
FROM jogador j
LEFT JOIN jogador_posicao p ON p.id_jogador = j.id_jogador
LEFT JOIN contrato ct ON ct.id_jogador = j.id_jogador
    AND ct.data_inicio <= CURRENT_DATE
    AND (ct.data_termino IS NULL OR ct.data_termino >= CURRENT_DATE)
LEFT JOIN clube c ON c.id_clube = ct.id_clube
ORDER BY j.id_jogador, p.posicao, c.nome;

-- 2. Artilharia por temporada: jogadores com pelo menos 15 gols.
-- SUM, GROUP BY, HAVING, INNER JOIN.
SELECT j.id_jogador, concat_ws(' ', j.primeiro_nome, j.nome_do_meio, j.ultimo_nome) AS jogador,
       e.temporada, SUM(e.gols) AS total_gols, SUM(e.assistencias) AS total_assistencias
FROM jogador j INNER JOIN estatistica e ON e.id_jogador = j.id_jogador
GROUP BY j.id_jogador, j.primeiro_nome, j.nome_do_meio, j.ultimo_nome, e.temporada
HAVING SUM(e.gols) >= 15
ORDER BY e.temporada, total_gols DESC, j.id_jogador;

-- 3. Avaliações cuja média das seis habilidades supera
-- a média geral das avaliações.
-- Consulta aninhada + AVG + INNER JOIN.
SELECT j.id_jogador, concat_ws(' ', j.primeiro_nome, j.nome_do_meio, j.ultimo_nome) AS jogador,
       r.data_registro,
       ROUND((a.velocidade+a.finalizacao+a.passe+a.drible+a.defesa+a.fisico)/6.0, 2) AS nota_media
FROM jogador j INNER JOIN avaliacao a ON a.id_jogador = j.id_jogador
INNER JOIN registro_desempenho r ON r.id_jogador=a.id_jogador AND r.numero_registro=a.numero_registro
WHERE (a.velocidade+a.finalizacao+a.passe+a.drible+a.defesa+a.fisico)/6.0 > (
    SELECT AVG((b.velocidade+b.finalizacao+b.passe+b.drible+b.defesa+b.fisico)/6.0)
    FROM avaliacao b
)
ORDER BY nota_media DESC, j.id_jogador;

-- 4. Investimentos em contratações por clube,
-- incluindo clubes sem entradas.
-- LEFT JOIN, COUNT, SUM, GROUP BY, COALESCE.
SELECT c.id_clube, c.nome, COUNT(t.id_transferencia) AS quantidade_transferencias,
       COALESCE(SUM(t.valor_transferencia),0) AS investimento_total
FROM clube c LEFT JOIN transferencia t ON t.id_clube_destino=c.id_clube
GROUP BY c.id_clube,c.nome
ORDER BY investimento_total DESC,c.id_clube;

-- 5. Centroavantes mais valiosos que todos os meias-centrais.
-- ALL + EXISTS (evita comparação com conjunto vazio).
SELECT j.id_jogador, concat_ws(' ',j.primeiro_nome,j.nome_do_meio,j.ultimo_nome) AS jogador,
       j.valor_mercado
FROM jogador j INNER JOIN jogador_posicao p ON p.id_jogador=j.id_jogador
WHERE p.posicao='Centroavante'
  AND EXISTS (SELECT 1 FROM jogador_posicao m WHERE m.posicao='Meia-central')
  AND j.valor_mercado > ALL (
      SELECT jm.valor_mercado FROM jogador jm
      INNER JOIN jogador_posicao m ON m.id_jogador=jm.id_jogador
      WHERE m.posicao='Meia-central'
  )
ORDER BY j.valor_mercado DESC,j.id_jogador;

-- 6. Jogadores de clubes fora da Inglaterra com participação
-- em gols superior à de pelo menos um registro de clube
-- inglês na mesma temporada.
-- ANY e SOME são sinônimos.
SELECT j.id_jogador, concat_ws(' ',j.primeiro_nome,j.nome_do_meio,j.ultimo_nome) AS jogador,
       c.nome AS clube,e.temporada,e.gols,e.assistencias,
       e.gols + e.assistencias AS participacoes_em_gols
FROM jogador j INNER JOIN estatistica e ON e.id_jogador=j.id_jogador
INNER JOIN clube c ON c.id_clube=e.id_clube
WHERE c.pais <> 'Inglaterra'
  AND (e.gols + e.assistencias) > ANY (
      SELECT x.gols + x.assistencias
      FROM estatistica x INNER JOIN clube cx ON cx.id_clube=x.id_clube
      WHERE cx.pais='Inglaterra' AND x.temporada=e.temporada
  )
ORDER BY participacoes_em_gols DESC,j.id_jogador;

-- 6b. Variante equivalente utilizando SOME.
SELECT j.id_jogador, concat_ws(' ',j.primeiro_nome,j.nome_do_meio,j.ultimo_nome) AS jogador,
       c.nome AS clube,e.temporada,e.gols,e.assistencias,
       e.gols + e.assistencias AS participacoes_em_gols
FROM jogador j INNER JOIN estatistica e ON e.id_jogador=j.id_jogador
INNER JOIN clube c ON c.id_clube=e.id_clube
WHERE c.pais <> 'Inglaterra'
  AND (e.gols + e.assistencias) > SOME (
      SELECT x.gols + x.assistencias
      FROM estatistica x INNER JOIN clube cx ON cx.id_clube=x.id_clube
      WHERE cx.pais='Inglaterra' AND x.temporada=e.temporada
  )
ORDER BY participacoes_em_gols DESC,j.id_jogador;

-- 7. Jogadores premiados individualmente que também
-- possuem título coletivo.
-- EXISTS correlacionado + IN + JOIN.
SELECT j.id_jogador, concat_ws(' ',j.primeiro_nome,j.nome_do_meio,j.ultimo_nome) AS jogador,
       p.nome_premio,p.data_premio,jc.papel_na_conquista
FROM jogador j INNER JOIN jogador_conquista jc ON jc.id_jogador=j.id_jogador
INNER JOIN premiacao_individual p ON p.id_conquista=jc.id_conquista
WHERE EXISTS (
    SELECT 1 FROM jogador_conquista jt
    WHERE jt.id_jogador=j.id_jogador
      AND jt.id_conquista IN (SELECT t.id_conquista FROM titulo_coletivo t)
)
ORDER BY j.id_jogador,p.data_premio;

-- Visão: ficha dos jogadores
-- Uma linha por jogador.
-- Agrega cada relação separadamente antes dos joins para
-- evitar multiplicação de gols, transferências e conquistas.
-- Totais de desempenho abrangem todos os registros estatísticos cadastrados.
-- Pressupõe registros estatísticos sem sobreposição de jogos.
-- Média histórica das avaliações com pesos iguais.
-- NULL indica ausência de avaliação, posição ou contrato vigente.
CREATE OR REPLACE VIEW olho_no_lance.vw_ficha_jogador AS
SELECT j.id_jogador, concat_ws(' ',j.primeiro_nome,j.nome_do_meio,j.ultimo_nome) AS jogador,
       j.nacionalidade,j.valor_mercado,p.posicoes,ct.clubes_vigentes,
       COALESCE(e.jogos,0) AS total_jogos, COALESCE(e.gols,0) AS total_gols,
       COALESCE(e.assistencias,0) AS total_assistencias,
       a.nota_media, COALESCE(t.transferencias,0) AS total_transferencias,
       COALESCE(t.valor_total,0) AS valor_total_transferencias,
       COALESCE(k.premios,0) AS total_premios, COALESCE(k.titulos,0) AS total_titulos
FROM olho_no_lance.jogador j
LEFT JOIN (
    SELECT id_jogador, string_agg(posicao, ', ' ORDER BY posicao) AS posicoes
    FROM olho_no_lance.jogador_posicao GROUP BY id_jogador
) p ON p.id_jogador=j.id_jogador
LEFT JOIN (
    SELECT ct.id_jogador,string_agg(DISTINCT c.nome, ', ' ORDER BY c.nome) AS clubes_vigentes
    FROM olho_no_lance.contrato ct INNER JOIN olho_no_lance.clube c ON c.id_clube=ct.id_clube
    WHERE ct.data_inicio <= CURRENT_DATE AND (ct.data_termino IS NULL OR ct.data_termino >= CURRENT_DATE)
    GROUP BY ct.id_jogador
) ct ON ct.id_jogador=j.id_jogador
LEFT JOIN (
    SELECT id_jogador,SUM(jogos_disputados) AS jogos,SUM(gols) AS gols,SUM(assistencias) AS assistencias
    FROM olho_no_lance.estatistica GROUP BY id_jogador
) e ON e.id_jogador=j.id_jogador
LEFT JOIN (
    SELECT id_jogador,ROUND(AVG((velocidade+finalizacao+passe+drible+defesa+fisico)/6.0),2) AS nota_media
    FROM olho_no_lance.avaliacao GROUP BY id_jogador
) a ON a.id_jogador=j.id_jogador
LEFT JOIN (
    SELECT id_jogador,COUNT(*) AS transferencias,SUM(valor_transferencia) AS valor_total
    FROM olho_no_lance.transferencia GROUP BY id_jogador
) t ON t.id_jogador=j.id_jogador
LEFT JOIN (
    SELECT jc.id_jogador,COUNT(pi.id_conquista) AS premios,COUNT(tc.id_conquista) AS titulos
    FROM olho_no_lance.jogador_conquista jc
    LEFT JOIN olho_no_lance.premiacao_individual pi ON pi.id_conquista=jc.id_conquista
    LEFT JOIN olho_no_lance.titulo_coletivo tc ON tc.id_conquista=jc.id_conquista
    GROUP BY jc.id_jogador
) k ON k.id_jogador=j.id_jogador;

-- Exemplo de utilização da visão.
SELECT * FROM olho_no_lance.vw_ficha_jogador ORDER BY nota_media DESC NULLS LAST,id_jogador;
-- Conferência: a visão deve ter uma linha por jogador.
SELECT (SELECT COUNT(*) FROM olho_no_lance.jogador) AS jogadores,
       COUNT(*) AS linhas_visao, COUNT(DISTINCT id_jogador) AS jogadores_distintos
FROM olho_no_lance.vw_ficha_jogador;

COMMIT;


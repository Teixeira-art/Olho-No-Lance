BEGIN;

LOCK TABLE olho_no_lance.contrato
IN SHARE ROW EXCLUSIVE MODE;

WITH ultimo_clube AS (
    SELECT DISTINCT ON (e.id_jogador)
        e.id_jogador,
        e.id_clube
    FROM olho_no_lance.estatistica e
    JOIN olho_no_lance.registro_desempenho r
        USING (id_jogador, numero_registro)
    ORDER BY
        e.id_jogador,
        r.data_registro DESC,
        e.numero_registro DESC
),

sem_vinculo AS (
    SELECT
        j.id_jogador,
        u.id_clube,
        j.valor_mercado
    FROM olho_no_lance.jogador j
    JOIN ultimo_clube u
        USING (id_jogador)
    WHERE NOT EXISTS (
        SELECT 1
        FROM olho_no_lance.contrato c
        WHERE c.id_jogador = j.id_jogador
          AND c.data_inicio <= CURRENT_DATE
          AND (
              c.data_termino IS NULL
              OR c.data_termino >= CURRENT_DATE
          )
    )
),

ultimo_id AS (
    SELECT COALESCE(MAX(id_contrato), 0) AS id
    FROM olho_no_lance.contrato
)

INSERT INTO olho_no_lance.contrato (
    id_contrato,
    tipo_vinculo,
    data_inicio,
    data_termino,
    valor_contratual,
    id_jogador,
    id_clube
)

SELECT
    (
        ultimo_id.id +
        ROW_NUMBER() OVER (ORDER BY s.id_jogador)
    )::INTEGER,
    'Definitivo',
    CURRENT_DATE,
    (CURRENT_DATE + INTERVAL '3 years')::DATE,
    ROUND(s.valor_mercado * 0.15, 2),
    s.id_jogador,
    s.id_clube

FROM sem_vinculo s
CROSS JOIN ultimo_id

RETURNING *;

COMMIT;

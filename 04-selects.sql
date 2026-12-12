-- 04_selects.sql
-- rodar depois do 03-inserts.sql

SET search_path TO campeonato_xadrez, public;

-- consulta 1: hotel com mais jogos e quantos foram
-- comparo com o MAX pra mostrar todos os hotéis se der empate
WITH contagem_hotel AS (
    SELECT
        nome_hotel,
        COUNT(*) AS total_jogos
    FROM jogo
    GROUP BY nome_hotel
)
SELECT
    nome_hotel,
    total_jogos
FROM contagem_hotel
WHERE total_jogos = (SELECT MAX(total_jogos) FROM contagem_hotel)
ORDER BY nome_hotel;


-- consulta 2: árbitros (nome e país) que apitaram jogos com jogador brasileiro
SELECT DISTINCT
    arb.nome_assoc AS nome_arbitro,
    pa.nome_pais   AS pais_arbitro
FROM jogo j
JOIN participante arb ON arb.num_assoc = j.num_arbitro
JOIN pais pa          ON pa.num_pais   = arb.num_pais
JOIN joga jg          ON jg.cod_jogo   = j.cod_jogo
JOIN participante jog ON jog.num_assoc = jg.num_assoc
JOIN pais pj          ON pj.num_pais   = jog.num_pais
WHERE pj.nome_pais = 'Brasil'
ORDER BY arb.nome_assoc;


-- consulta 3: jogadores que só jogaram em hotéis onde estavam hospedados
-- a data do jogo tem que cair dentro da estadia naquele hotel
SELECT
    p.num_assoc,
    p.nome_assoc AS nome_jogador
FROM participante p
WHERE p.tipo = 'J'
  -- precisa ter jogado pelo menos um jogo
  AND EXISTS (
      SELECT 1
      FROM joga jg
      WHERE jg.num_assoc = p.num_assoc
  )
  -- e não pode existir jogo dele sem hospedagem correspondente
  AND NOT EXISTS (
      SELECT 1
      FROM joga jg
      JOIN jogo j ON j.cod_jogo = jg.cod_jogo
      WHERE jg.num_assoc = p.num_assoc
        AND NOT EXISTS (
            SELECT 1
            FROM acomoda a
            WHERE a.num_assoc  = p.num_assoc
              AND a.nome_hotel = j.nome_hotel
              AND j.data_jogo >= a.data_entrada
              AND (a.data_saida IS NULL OR j.data_jogo <= a.data_saida)
        )
  )
ORDER BY p.nome_assoc;


-- consulta 4: participantes que já foram jogador e também árbitro
-- (olhando todos os campeonatos)
SELECT
    p.num_assoc,
    p.nome_assoc
FROM participante p
JOIN campeonato c ON c.num_assoc = p.num_assoc
GROUP BY p.num_assoc, p.nome_assoc
HAVING COUNT(DISTINCT c.tipo_part) = 2
ORDER BY p.nome_assoc;


-- consulta 5: programação dos jogos por hotel, ordenada por data e salão
-- uma linha por jogo, com brancas e pretas em colunas separadas
SELECT
    j.nome_hotel,
    j.data_jogo,
    j.id_sal       AS salao,
    j.cod_jogo,
    jb.nome_assoc  AS jogador_brancas,
    pb.nome_pais   AS pais_brancas,
    jgb.cor        AS cor_brancas,
    jp.nome_assoc  AS jogador_pretas,
    pp.nome_pais   AS pais_pretas,
    jgp.cor        AS cor_pretas,
    arb.nome_assoc AS arbitro,
    pa.nome_pais   AS pais_arbitro
FROM jogo j
JOIN participante arb ON arb.num_assoc = j.num_arbitro
JOIN pais pa          ON pa.num_pais   = arb.num_pais
JOIN joga jgb         ON jgb.cod_jogo  = j.cod_jogo AND jgb.cor = 'B'
JOIN participante jb  ON jb.num_assoc  = jgb.num_assoc
JOIN pais pb          ON pb.num_pais   = jb.num_pais
JOIN joga jgp         ON jgp.cod_jogo  = j.cod_jogo AND jgp.cor = 'P'
JOIN participante jp  ON jp.num_assoc  = jgp.num_assoc
JOIN pais pp          ON pp.num_pais   = jp.num_pais
ORDER BY j.nome_hotel, j.data_jogo, j.id_sal, j.cod_jogo;
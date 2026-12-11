-- 05-inserts-errors.sql
-- rodar depois do 03-inserts.sql
-- compativel com DBeaver (Alt+X) e psql: cada teste roda em subtransacao (DO $$ ... EXCEPTION)
-- os erros esperados aparecem na aba Output (RAISE NOTICE) sem abortar o script nem sujar o banco

SET search_path TO campeonato_xadrez, public;


-- ============================================================================
-- PARTE 1: RESTRICOES DE 01-tables.sql (CHECK, FK, UNIQUE, PK)
-- ============================================================================

-- 1.1 pais: num_clubes negativo (CHECK num_clubes >= 0)
DO $$
BEGIN
    INSERT INTO pais (num_pais, nome_pais, num_clubes) VALUES
        (99, 'País Inválido', -1);
    RAISE WARNING 'FALHA (1.1): era esperado erro, mas inseriu sem falhar';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'OK (1.1 - pais.num_clubes < 0): %', SQLERRM;
END $$;

-- 1.2 participante: tipo diferente de 'J' ou 'A'
DO $$
BEGIN
    INSERT INTO participante (num_assoc, nome_assoc, tel_contato, endereco, num_pais, tipo, nivel) VALUES
        (901, 'Tipo Inválido', '1199999-9999', 'Rua Teste, 1', 3, 'X', 5);
    RAISE WARNING 'FALHA (1.2): era esperado erro, mas inseriu sem falhar';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'OK (1.2 - participante.tipo invalido): %', SQLERRM;
END $$;

-- 1.3 participante: jogador ('J') com nivel fora de 1..10
DO $$
BEGIN
    INSERT INTO participante (num_assoc, nome_assoc, tel_contato, endereco, num_pais, tipo, nivel) VALUES
        (902, 'Nível Inválido', '1199999-9999', 'Rua Teste, 2', 3, 'J', 11);
    RAISE WARNING 'FALHA (1.3): era esperado erro, mas inseriu sem falhar';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'OK (1.3 - participante.nivel fora de 1..10): %', SQLERRM;
END $$;

-- 1.4 participante: arbitro ('A') com nivel preenchido (deve ser NULL)
DO $$
BEGIN
    INSERT INTO participante (num_assoc, nome_assoc, tel_contato, endereco, num_pais, tipo, nivel) VALUES
        (903, 'Árbitro com Nível', '1199999-9999', 'Rua Teste, 3', 3, 'A', 7);
    RAISE WARNING 'FALHA (1.4): era esperado erro, mas inseriu sem falhar';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'OK (1.4 - arbitro com nivel nao nulo): %', SQLERRM;
END $$;

-- 1.5 participante: pais inexistente (FK para pais)
DO $$
BEGIN
    INSERT INTO participante (num_assoc, nome_assoc, tel_contato, endereco, num_pais, tipo, nivel) VALUES
        (904, 'Sem País', '1199999-9999', 'Rua Teste, 4', 999, 'J', 5);
    RAISE WARNING 'FALHA (1.5): era esperado erro, mas inseriu sem falhar';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'OK (1.5 - FK num_pais inexistente): %', SQLERRM;
END $$;

-- 1.6 campeonato: tipo_part invalido
DO $$
BEGIN
    INSERT INTO campeonato (num_assoc, tipo_part, nome_camp) VALUES
        (101, 'Z', 'Mundial Teste 2026');
    RAISE WARNING 'FALHA (1.6): era esperado erro, mas inseriu sem falhar';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'OK (1.6 - campeonato.tipo_part invalido): %', SQLERRM;
END $$;

-- 1.7 acomoda: data_saida anterior a data_entrada
DO $$
BEGIN
    INSERT INTO acomoda (data_entrada, data_saida, num_assoc, nome_hotel) VALUES
        ('2026-10-15', '2026-10-10', 101, 'Hotel Paulista');
    RAISE WARNING 'FALHA (1.7): era esperado erro, mas inseriu sem falhar';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'OK (1.7 - acomoda data_saida < data_entrada): %', SQLERRM;
END $$;

-- 1.8 salao: capacidade <= 0
DO $$
BEGIN
    INSERT INTO salao (id_sal, nome_hotel, capacidade) VALUES
        (9, 'Hotel Paulista', 0);
    RAISE WARNING 'FALHA (1.8): era esperado erro, mas inseriu sem falhar';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'OK (1.8 - salao.capacidade <= 0): %', SQLERRM;
END $$;

-- 1.9 jogo: entr_vend negativo
DO $$
BEGIN
    INSERT INTO jogo (cod_jogo, data_jogo, id_sal, nome_hotel, num_arbitro, entr_vend) VALUES
        (901, '2026-10-20', 1, 'Hotel Jardins', 201, -5);
    RAISE WARNING 'FALHA (1.9): era esperado erro, mas inseriu sem falhar';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'OK (1.9 - jogo.entr_vend < 0): %', SQLERRM;
END $$;

-- 1.10 joga: cor diferente de 'B' ou 'P'
DO $$
BEGIN
    INSERT INTO joga (cor, num_assoc, cod_jogo) VALUES
        ('V', 105, 1);
    RAISE WARNING 'FALHA (1.10): era esperado erro, mas inseriu sem falhar';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'OK (1.10 - joga.cor invalida): %', SQLERRM;
END $$;

-- 1.11 joga: dois jogadores com a mesma cor no mesmo jogo (UNIQUE (cod_jogo, cor))
DO $$
BEGIN
    INSERT INTO joga (cor, num_assoc, cod_jogo) VALUES
        ('B', 105, 1);
    RAISE WARNING 'FALHA (1.11): era esperado erro, mas inseriu sem falhar';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'OK (1.11 - UNIQUE cor por jogo): %', SQLERRM;
END $$;


-- ============================================================================
-- PARTE 2: REGRAS DE 02-triggers.sql (R1 a R7 e Extras A e B)
-- ============================================================================

-- R1 (adiado): jogo com apenas 1 jogador (exige exatamente 2)
DO $$
BEGIN
    INSERT INTO jogo (cod_jogo, data_jogo, id_sal, nome_hotel, num_arbitro, entr_vend) VALUES
        (902, '2026-10-20', 1, 'Hotel Jardins', 201, 10);
    INSERT INTO joga (cor, num_assoc, cod_jogo) VALUES
        ('B', 101, 902);
    INSERT INTO movimento (id_mov, cod_jogo, jogada, comentario) VALUES
        (1, 902, 'e4', 'Movimento válido para isolar a R1');
    SET CONSTRAINTS ALL IMMEDIATE;
    RAISE WARNING 'FALHA (R1): era esperado erro, mas passou na verificacao';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'OK (R1 - jogo com 1 jogador): %', SQLERRM;
END $$;

-- R2 (imediato): arbitro do mesmo pais de um dos jogadores
-- jogo 3 tem arbitro 203 (Brasil, pais 3); jogador 101 tambem e do Brasil
DO $$
BEGIN
    INSERT INTO joga (cor, num_assoc, cod_jogo) VALUES
        ('B', 101, 3);
    RAISE WARNING 'FALHA (R2): era esperado erro, mas inseriu sem falhar';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'OK (R2 - arbitro e jogador do mesmo pais): %', SQLERRM;
END $$;

-- R3 (adiado): participante sem nenhum jogo (nao joga e nao arbitra)
-- recebe acomodacao para nao falhar antes na Extra A
DO $$
BEGIN
    INSERT INTO participante (num_assoc, nome_assoc, tel_contato, endereco, num_pais, tipo, nivel) VALUES
        (905, 'Jogador Ocioso', '1199999-0905', 'Rua Sem Jogo, 10', 5, 'J', 6);
    INSERT INTO acomoda (data_entrada, data_saida, num_assoc, nome_hotel) VALUES
        ('2026-10-09', '2026-10-12', 905, 'Hotel Paulista');
    SET CONSTRAINTS ALL IMMEDIATE;
    RAISE WARNING 'FALHA (R3): era esperado erro, mas passou na verificacao';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'OK (R3 - participante sem jogo): %', SQLERRM;
END $$;

-- R4 (imediato): entradas vendidas acima da capacidade do salao
-- salao 1 do Hotel Jardins tem capacidade 40
DO $$
BEGIN
    INSERT INTO jogo (cod_jogo, data_jogo, id_sal, nome_hotel, num_arbitro, entr_vend) VALUES
        (903, '2026-10-21', 1, 'Hotel Jardins', 201, 41);
    RAISE WARNING 'FALHA (R4): era esperado erro, mas inseriu sem falhar';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'OK (R4 - entradas acima da capacidade): %', SQLERRM;
END $$;

-- R5 (adiado): jogo sem nenhum movimento
-- tem 2 jogadores de paises diferentes do arbitro para isolar a R5
DO $$
BEGIN
    INSERT INTO jogo (cod_jogo, data_jogo, id_sal, nome_hotel, num_arbitro, entr_vend) VALUES
        (904, '2026-10-22', 1, 'Hotel Jardins', 201, 20);
    INSERT INTO joga (cor, num_assoc, cod_jogo) VALUES
        ('B', 101, 904),
        ('P', 103, 904);
    SET CONSTRAINTS ALL IMMEDIATE;
    RAISE WARNING 'FALHA (R5): era esperado erro, mas passou na verificacao';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'OK (R5 - jogo sem movimento): %', SQLERRM;
END $$;

-- R6 (PK de joga): jogador jogando contra si mesmo no mesmo jogo
DO $$
BEGIN
    INSERT INTO jogo (cod_jogo, data_jogo, id_sal, nome_hotel, num_arbitro, entr_vend) VALUES
        (905, '2026-10-23', 1, 'Hotel Jardins', 201, 20);
    INSERT INTO joga (cor, num_assoc, cod_jogo) VALUES
        ('B', 101, 905),
        ('P', 101, 905);
    RAISE WARNING 'FALHA (R6): era esperado erro, mas inseriu sem falhar';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'OK (R6 - jogador contra si mesmo): %', SQLERRM;
END $$;

-- R7 (UNIQUE em jogo): mais de um jogo no mesmo dia e salao
-- ja existe o jogo 1 em '2026-10-10', salao 1, 'Hotel Paulista'
DO $$
BEGIN
    INSERT INTO jogo (cod_jogo, data_jogo, id_sal, nome_hotel, num_arbitro, entr_vend) VALUES
        (906, '2026-10-10', 1, 'Hotel Paulista', 202, 30);
    RAISE WARNING 'FALHA (R7): era esperado erro, mas inseriu sem falhar';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'OK (R7 - mais de 1 jogo no mesmo dia/salao): %', SQLERRM;
END $$;

-- Extra A (adiado): participante sem nenhuma acomodacao
-- arbitra um jogo valido (2 jogadores e 1 movimento) para isolar a Extra A
DO $$
BEGIN
    INSERT INTO participante (num_assoc, nome_assoc, tel_contato, endereco, num_pais, tipo, nivel) VALUES
        (906, 'Árbitro Sem Hotel', '8133333-0906', 'Av. Sem Hotel, 50', 5, 'A', NULL);
    INSERT INTO jogo (cod_jogo, data_jogo, id_sal, nome_hotel, num_arbitro, entr_vend) VALUES
        (907, '2026-10-24', 1, 'Hotel Jardins', 906, 15);
    INSERT INTO joga (cor, num_assoc, cod_jogo) VALUES
        ('B', 101, 907),
        ('P', 103, 907);
    INSERT INTO movimento (id_mov, cod_jogo, jogada, comentario) VALUES
        (1, 907, 'd4', 'Movimento válido para isolar a Extra A');
    SET CONSTRAINTS ALL IMMEDIATE;
    RAISE WARNING 'FALHA (Extra A): era esperado erro, mas passou na verificacao';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'OK (Extra A - participante sem acomodacao): %', SQLERRM;
END $$;

-- Extra B.1 (imediato): participante do tipo 'J' tentando arbitrar um jogo
DO $$
BEGIN
    INSERT INTO jogo (cod_jogo, data_jogo, id_sal, nome_hotel, num_arbitro, entr_vend) VALUES
        (908, '2026-10-25', 1, 'Hotel Jardins', 101, 15);
    RAISE WARNING 'FALHA (Extra B.1): era esperado erro, mas inseriu sem falhar';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'OK (Extra B.1 - jogador tentando arbitrar): %', SQLERRM;
END $$;

-- Extra B.2 (imediato): participante do tipo 'A' tentando jogar uma partida
DO $$
BEGIN
    INSERT INTO jogo (cod_jogo, data_jogo, id_sal, nome_hotel, num_arbitro, entr_vend) VALUES
        (909, '2026-10-26', 1, 'Hotel Jardins', 201, 15);
    INSERT INTO joga (cor, num_assoc, cod_jogo) VALUES
        ('B', 201, 909);
    RAISE WARNING 'FALHA (Extra B.2): era esperado erro, mas inseriu sem falhar';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'OK (Extra B.2 - arbitro tentando jogar): %', SQLERRM;
END $$;

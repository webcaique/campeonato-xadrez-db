-- 03_inserts.sql
-- rodar depois do 02_triggers.sql

SET search_path TO campeonato_xadrez, public;

BEGIN;

-- zera as tabelas pra poder rodar de novo
TRUNCATE TABLE
    movimento, joga, jogo, meio, salao, acomoda, hotel, campeonato, participante, pais
RESTART IDENTITY CASCADE;


-- países
INSERT INTO pais (num_pais, nome_pais, num_clubes) VALUES
    (1, 'Alemanha',  120),
    (2, 'Argentina',  85),
    (3, 'Brasil',    150),
    (4, 'Espanha',   110),
    (5, 'Japão',      40),
    (6, 'Noruega',    65),
    (7, 'Rússia',    210);


-- hotéis, salões e meios de transmissão
INSERT INTO hotel (nome_hotel, telefone, endereco_hotel) VALUES
    ('Hotel Paulista',   '113001-1000', 'Av. Paulista, 1500 - São Paulo'),
    ('Hotel Ibirapuera', '113002-2000', 'Av. Ibirapuera, 800 - São Paulo'),
    ('Hotel Jardins',    '113003-3000', 'Rua Oscar Freire, 400 - São Paulo');

INSERT INTO salao (id_sal, nome_hotel, capacidade) VALUES
    (1, 'Hotel Paulista',   100),
    (2, 'Hotel Paulista',    60),
    (1, 'Hotel Ibirapuera',  80),
    (2, 'Hotel Ibirapuera',  50),
    (1, 'Hotel Jardins',     40);

INSERT INTO meio (meio, id_sal, nome_hotel) VALUES
    ('TV',        1, 'Hotel Paulista'),
    ('Streaming', 1, 'Hotel Paulista'),
    ('Rádio',     2, 'Hotel Paulista'),
    ('TV',        1, 'Hotel Ibirapuera'),
    ('Streaming', 2, 'Hotel Ibirapuera'),
    ('Rádio',     1, 'Hotel Jardins');


-- participantes: 6 jogadores (J) e 3 árbitros (A)
INSERT INTO participante (num_assoc, nome_assoc, tel_contato, endereco, num_pais, tipo, nivel) VALUES
    -- jogadores
    (101, 'Lucas Silva',      '1199999-0101', 'Rua das Flores, 10 - SP',      3, 'J',  9),
    (102, 'Mariana Costa',    '1199999-0102', 'Av. Brasil, 220 - RJ',         3, 'J',  8),
    (103, 'Magnus Lindqvist', '4798888-0103', 'Karl Johans gate, 5 - Oslo',   6, 'J', 10),
    (104, 'Elena Volkov',     '7997777-0104', 'Tverskaya St, 12 - Moscou',    7, 'J',  9),
    (105, 'Mateo Gómez',      '5496666-0105', 'Av. Corrientes, 300 - B.A.',   2, 'J',  7),
    (106, 'Hans Weber',       '4995555-0106', 'Unter den Linden, 8 - Berlim', 1, 'J',  8),
    -- árbitros (nivel NULL)
    (201, 'Carlos Mendoza',   '3494444-0201', 'Gran Vía, 45 - Madri',         4, 'A', NULL),
    (202, 'Sofia Petrov',     '7993333-0202', 'Arbat St, 20 - Moscou',        7, 'A', NULL),
    (203, 'Roberto Almeida',  '1192222-0203', 'Rua Augusta, 900 - SP',        3, 'A', NULL);


-- histórico de campeonatos
-- o 201 e o 203 já foram jogadores e agora são árbitros, o resto manteve o papel
INSERT INTO campeonato (num_assoc, tipo_part, nome_camp) VALUES
    -- anteriores
    (101, 'J', 'Mundial Buenos Aires 2024'),
    (103, 'J', 'Mundial Madri 2022'),
    (103, 'J', 'Mundial Buenos Aires 2024'),
    (104, 'J', 'Mundial Buenos Aires 2024'),
    (106, 'J', 'Mundial Madri 2022'),
    (201, 'J', 'Mundial Madri 2022'),
    (202, 'A', 'Mundial Buenos Aires 2024'),
    (203, 'J', 'Mundial Rio 2020'),
    (203, 'A', 'Mundial Buenos Aires 2024'),
    -- atual
    (101, 'J', 'Mundial São Paulo 2026'),
    (102, 'J', 'Mundial São Paulo 2026'),
    (103, 'J', 'Mundial São Paulo 2026'),
    (104, 'J', 'Mundial São Paulo 2026'),
    (105, 'J', 'Mundial São Paulo 2026'),
    (106, 'J', 'Mundial São Paulo 2026'),
    (201, 'A', 'Mundial São Paulo 2026'),
    (202, 'A', 'Mundial São Paulo 2026'),
    (203, 'A', 'Mundial São Paulo 2026');


-- acomodações
-- 101, 103 e 106 só jogam em hotéis onde estão hospedados
-- 102, 104 e 105 jogam em pelo menos um hotel onde não estão
INSERT INTO acomoda (data_entrada, data_saida, num_assoc, nome_hotel) VALUES
    -- atendem a consulta 3
    ('2026-10-09', '2026-10-10', 101, 'Hotel Paulista'),
    ('2026-10-11', '2026-10-12', 101, 'Hotel Ibirapuera'),
    ('2026-10-09', '2026-10-11', 103, 'Hotel Paulista'),
    ('2026-10-12', '2026-10-13', 103, 'Hotel Ibirapuera'),
    ('2026-10-10', '2026-10-12', 106, 'Hotel Paulista'),
    ('2026-10-13', '2026-10-14', 106, 'Hotel Jardins'),
    -- não atendem
    ('2026-10-09', '2026-10-14', 102, 'Hotel Paulista'),   -- também joga no Jardins
    ('2026-10-10', '2026-10-12', 104, 'Hotel Ibirapuera'), -- também joga no Paulista
    ('2026-10-09', '2026-10-13', 105, 'Hotel Jardins'),    -- joga no Paulista e no Ibirapuera
    -- árbitros
    ('2026-10-09', '2026-10-12', 201, 'Hotel Paulista'),
    ('2026-10-09', '2026-10-14', 202, 'Hotel Paulista'),
    ('2026-10-10', '2026-10-13', 203, 'Hotel Ibirapuera');


-- jogos: 3 no Paulista, 2 no Ibirapuera e 1 no Jardins
INSERT INTO jogo (cod_jogo, data_jogo, id_sal, nome_hotel, num_arbitro, entr_vend) VALUES
    (1, '2026-10-10', 1, 'Hotel Paulista',   201,  90), -- árb. Espanha
    (2, '2026-10-10', 2, 'Hotel Paulista',   202,  55), -- árb. Rússia
    (3, '2026-10-11', 1, 'Hotel Paulista',   203, 100), -- árb. Brasil, lotado
    (4, '2026-10-11', 1, 'Hotel Ibirapuera', 201,  70), -- árb. Espanha
    (5, '2026-10-12', 2, 'Hotel Ibirapuera', 203,  40), -- árb. Brasil
    (6, '2026-10-13', 1, 'Hotel Jardins',    202,  35); -- árb. Rússia


-- joga: 2 jogadores por jogo (B e P), nenhum do país do árbitro
INSERT INTO joga (cor, num_assoc, cod_jogo) VALUES
    -- jogo 1, árb. 201 (Espanha): 101 Brasil x 103 Noruega
    ('B', 101, 1), ('P', 103, 1),
    -- jogo 2, árb. 202 (Rússia): 102 Brasil x 105 Argentina
    ('B', 102, 2), ('P', 105, 2),
    -- jogo 3, árb. 203 (Brasil): 104 Rússia x 106 Alemanha
    ('B', 104, 3), ('P', 106, 3),
    -- jogo 4, árb. 201 (Espanha): 101 Brasil x 104 Rússia
    ('B', 101, 4), ('P', 104, 4),
    -- jogo 5, árb. 203 (Brasil): 103 Noruega x 105 Argentina
    ('B', 103, 5), ('P', 105, 5),
    -- jogo 6, árb. 202 (Rússia): 102 Brasil x 106 Alemanha
    ('B', 102, 6), ('P', 106, 6);


-- movimentos
INSERT INTO movimento (id_mov, cod_jogo, jogada, comentario) VALUES
    (1, 1, 'e4',   'Abertura clássica do peão do rei'),
    (2, 1, 'c5',   'Defesa Siciliana'),
    (3, 1, 'Cf3',  'Desenvolvimento natural do cavalo'),
    (1, 2, 'd4',   'Abertura do peão da dama'),
    (2, 2, 'Cf6',  'Defesa Índia'),
    (1, 3, 'c4',   'Abertura Inglesa'),
    (2, 3, 'e5',   'Resposta simétrica invertida'),
    (1, 4, 'e4',   'Controle imediato do centro'),
    (2, 4, 'e5',   'Jogo aberto'),
    (1, 5, 'd4',   'Pressão central'),
    (2, 5, 'd5',   'Gambito da Dama em potencial'),
    (1, 6, 'Cf3',  'Abertura Réti'),
    (2, 6, 'd5',   'Ocupação do centro pelas pretas');

COMMIT;
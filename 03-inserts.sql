-- 03_inserts.sql
-- rodar depois do 02_triggers.sql

SET search_path TO campeonato_xadrez, public;

BEGIN;

-- Limpa dados antigos caso o arquivo seja reexecutado isoladamente
TRUNCATE TABLE
    movimento, joga, jogo, meio, salao, acomoda, hotel, campeonato, participante, pais
RESTART IDENTITY CASCADE;


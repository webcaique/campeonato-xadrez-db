/* =====================================================================
   ARQUIVO 03 - CARGA DE DADOS (DML / INSERTS)
   Projeto: Campeonato de Xadrez (EP03 - BD1)
   Ordem de execução: 3º
   Pré-requisito: 01_tabelas.sql e 02_triggers.sql
   ===================================================================== */

SET search_path TO campeonato_xadrez, public;

BEGIN;

-- Limpa dados antigos caso o arquivo seja reexecutado isoladamente
TRUNCATE TABLE
    movimento, joga, jogo, meio, salao, acomoda, hotel, campeonato, participante, pais
RESTART IDENTITY CASCADE;


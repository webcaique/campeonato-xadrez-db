/* =====================================================================
   ARQUIVO 01 - CRIAÇÃO DAS TABELAS (DDL)
   Projeto: Campeonato de Xadrez (EP03 - BD1)
   Ordem de execução: 1º
   Pré-requisito: Nenhum (reseta o schema inteiro do zero)
   ===================================================================== */

DROP SCHEMA IF EXISTS campeonato_xadrez CASCADE;
CREATE SCHEMA campeonato_xadrez;
SET search_path TO campeonato_xadrez, public;

CREATE TABLE pais (
    num_pais INTEGER PRIMARY KEY,
    nome_pais VARCHAR(50) NOT NULL,
    num_clubes INTEGER NOT NULL CHECK (num_clubes >= 0)
);

CREATE TABLE participante (
    num_assoc INTEGER PRIMARY KEY,
    nome_assoc VARCHAR(100) NOT NULL,
    tel_contato VARCHAR(14) NOT NULL,
    endereco VARCHAR(50) NOT NULL,
    num_pais INTEGER NOT NULL
        REFERENCES pais(num_pais)
        ON DELETE RESTRICT,
    tipo CHAR NOT NULL 
        CHECK (tipo IN ('J', 'A')),
    nivel INTEGER,
    CHECK (
        (tipo = 'J' AND nivel IS NOT NULL AND nivel BETWEEN 1 AND 10) OR
        (tipo = 'A' AND nivel IS NULL)
    )
);

CREATE TABLE campeonato (
    num_assoc INTEGER NOT NULL
        REFERENCES participante(num_assoc)
        ON DELETE CASCADE,
    tipo_part CHAR NOT NULL
        CHECK (tipo_part IN ('J', 'A')),
    nome_camp VARCHAR(100) NOT NULL,
    PRIMARY KEY (nome_camp, num_assoc)
);

CREATE TABLE hotel (
    nome_hotel VARCHAR(50) PRIMARY KEY,
    telefone VARCHAR(14) NOT NULL,
    endereco_hotel VARCHAR(50) NOT NULL
);

CREATE TABLE acomoda (
  data_entrada DATE NOT NULL,
  data_saida DATE,
  num_assoc INTEGER NOT NULL
      REFERENCES participante(num_assoc)
      ON DELETE CASCADE,
  nome_hotel VARCHAR(50) NOT NULL
      REFERENCES hotel(nome_hotel)
      ON DELETE RESTRICT,
  PRIMARY KEY (data_entrada, num_assoc, nome_hotel),
  CHECK (data_saida IS NULL OR data_saida >= data_entrada)
);

CREATE TABLE salao (
    id_sal INTEGER,
    nome_hotel VARCHAR(50)
        REFERENCES hotel(nome_hotel)
        ON DELETE CASCADE,
    capacidade INTEGER NOT NULL
        CHECK (capacidade > 0),
    PRIMARY KEY (id_sal, nome_hotel)
);

CREATE TABLE meio (
    meio VARCHAR(50) NOT NULL,
    id_sal INTEGER,
    nome_hotel VARCHAR(50),
    PRIMARY KEY (meio, id_sal, nome_hotel),
    FOREIGN KEY (id_sal, nome_hotel)
        REFERENCES salao(id_sal, nome_hotel)
        ON DELETE CASCADE
);

CREATE TABLE jogo (
    cod_jogo INTEGER PRIMARY KEY,
    data_jogo DATE NOT NULL,
    id_sal INTEGER NOT NULL,
    nome_hotel VARCHAR(50) NOT NULL,
    num_arbitro INTEGER NOT NULL
        REFERENCES participante(num_assoc)
        ON DELETE RESTRICT,
    entr_vend INTEGER NOT NULL
        CHECK (entr_vend >= 0),
    FOREIGN KEY (id_sal, nome_hotel)
        REFERENCES salao(id_sal, nome_hotel)
        ON DELETE RESTRICT
);

CREATE TABLE joga (
    cor CHAR NOT NULL CHECK (cor IN ('B', 'P')),
    num_assoc INTEGER NOT NULL
        REFERENCES participante(num_assoc)
        ON DELETE CASCADE,
    cod_jogo INTEGER NOT NULL
        REFERENCES jogo(cod_jogo)
        ON DELETE CASCADE,
    PRIMARY KEY (num_assoc, cod_jogo),
    UNIQUE (cod_jogo, cor)
);

CREATE TABLE movimento (
    id_mov INTEGER,
    cod_jogo INTEGER
        REFERENCES jogo(cod_jogo)
        ON DELETE CASCADE,
    jogada VARCHAR(10) NOT NULL,
    comentario VARCHAR(100),
    PRIMARY KEY (id_mov, cod_jogo)
);
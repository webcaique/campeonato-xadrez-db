DROP DATABASE IF EXISTS campeonato_xadrez;

CREATE DATABASE campeonato_xadrez;

\connect campeonato_xadrez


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

/* =====================================================================

   Regras tratadas:
     R1) Participante deve ter pelo menos uma acomodação
     R2) Participante deve jogar ou arbitrar pelo menos um jogo
     R3) Todo jogo deve ter exatamente 2 jogadores

    Mínimo exigido: 11

   ===================================================================== */

BEGIN;


/* ---------------------------------------------------------------------
   Remover os 7 gatilhos AFTER antigos (imediatos)
   CREATE CONSTRAINT TRIGGER com o mesmo nome daria erro.
   --------------------------------------------------------------------- */
DROP TRIGGER IF EXISTS trg_jogo_dois_jogadores                  ON jogo;
DROP TRIGGER IF EXISTS trg_joga_dois_jogadores                  ON joga;
DROP TRIGGER IF EXISTS trg_participante_tem_jogo_part           ON participante;
DROP TRIGGER IF EXISTS trg_participante_tem_jogo_joga           ON joga;
DROP TRIGGER IF EXISTS trg_participante_tem_jogo_jogo           ON jogo;
DROP TRIGGER IF EXISTS trg_participante_tem_acomodacao_part     ON participante;
DROP TRIGGER IF EXISTS trg_participante_tem_acomodacao_acomoda  ON acomoda;


/* ---------------------------------------------------------------------
   PARTE 2 - Funções auxiliares de verificação (uma por regra)

   Cada uma recebe a CHAVE do que precisa ser conferido e só valida se
   a linha "dona" da regra ainda existe. Isso evita falso erro quando a
   exclusão é legítima (ex.: apagar um jogo remove os joga em cascata).

   Concorrência: antes de contar, cada função trava a linha "dona" com
   FOR NO KEY UPDATE. Assim, duas transações que removem vínculos do
   mesmo participante/jogo são verificadas uma de cada vez, e a segunda
   enxerga o resultado da primeira (sem "write skew"). Usa-se NO KEY
   UPDATE, e não UPDATE, para não conflitar com o FOR KEY SHARE que as
   chaves estrangeiras (acomoda, joga) já tomam nessa linha.
   --------------------------------------------------------------------- */

-- R1: participante existente precisa de >= 1 acomodação
CREATE OR REPLACE FUNCTION chk_acomodacao(p_num INTEGER)
RETURNS void AS $$
BEGIN
    IF p_num IS NULL THEN
        RETURN;
    END IF;

    PERFORM 1 FROM participante WHERE num_assoc = p_num FOR NO KEY UPDATE;

    IF EXISTS (SELECT 1 FROM participante WHERE num_assoc = p_num)
       AND NOT EXISTS (SELECT 1 FROM acomoda WHERE num_assoc = p_num) THEN
        RAISE EXCEPTION 'Participante % deve ter pelo menos uma acomodação.', p_num;
    END IF;
END;
$$ LANGUAGE plpgsql;

-- R2: participante existente precisa jogar ou arbitrar >= 1 jogo
CREATE OR REPLACE FUNCTION chk_jogo_participante(p_num INTEGER)
RETURNS void AS $$
BEGIN
    IF p_num IS NULL THEN
        RETURN;
    END IF;

    PERFORM 1 FROM participante WHERE num_assoc = p_num FOR NO KEY UPDATE;

    IF EXISTS (SELECT 1 FROM participante WHERE num_assoc = p_num)
       AND NOT EXISTS (SELECT 1 FROM joga WHERE num_assoc = p_num)
       AND NOT EXISTS (SELECT 1 FROM jogo WHERE num_arbitro = p_num) THEN
        RAISE EXCEPTION 'Participante % deve jogar ou arbitrar pelo menos um jogo.', p_num;
    END IF;
END;
$$ LANGUAGE plpgsql;

-- R3: jogo existente precisa ter exatamente 2 jogadores
CREATE OR REPLACE FUNCTION chk_dois_jogadores(p_cod INTEGER)
RETURNS void AS $$
DECLARE
    v_qtd INTEGER;
BEGIN
    IF p_cod IS NULL THEN
        RETURN;
    END IF;

    PERFORM 1 FROM jogo WHERE cod_jogo = p_cod FOR NO KEY UPDATE;

    IF EXISTS (SELECT 1 FROM jogo WHERE cod_jogo = p_cod) THEN
        SELECT COUNT(*) INTO v_qtd FROM joga WHERE cod_jogo = p_cod;
        IF v_qtd <> 2 THEN
            RAISE EXCEPTION 'O jogo % deve ter exatamente 2 jogadores (tem %).', p_cod, v_qtd;
        END IF;
    END IF;
END;
$$ LANGUAGE plpgsql;


/* ---------------------------------------------------------------------

   Em UPDATE e DELETE verificam também OLD (o participante/jogo que
   "perdeu" um vínculo), não só NEW.
   Retornam NULL porque são gatilhos AFTER.
   --------------------------------------------------------------------- */

-- tabela participante -> R1
CREATE OR REPLACE FUNCTION fn_participante_tem_acomodacao_part()
RETURNS TRIGGER AS $$
BEGIN
    PERFORM chk_acomodacao(NEW.num_assoc);
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- tabela acomoda -> R1
CREATE OR REPLACE FUNCTION fn_participante_tem_acomodacao_acomoda()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        PERFORM chk_acomodacao(OLD.num_assoc);
    END IF;
    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        PERFORM chk_acomodacao(NEW.num_assoc);
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- tabela participante -> R2
CREATE OR REPLACE FUNCTION fn_participante_tem_jogo_part()
RETURNS TRIGGER AS $$
BEGIN
    PERFORM chk_jogo_participante(NEW.num_assoc);
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- tabela joga -> R2
CREATE OR REPLACE FUNCTION fn_participante_tem_jogo_joga()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        PERFORM chk_jogo_participante(OLD.num_assoc);
    END IF;
    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        PERFORM chk_jogo_participante(NEW.num_assoc);
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- tabela jogo -> R2 (o árbitro é um participante que "joga" como árbitro)
CREATE OR REPLACE FUNCTION fn_participante_tem_jogo_jogo()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        PERFORM chk_jogo_participante(OLD.num_arbitro);
    END IF;
    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        PERFORM chk_jogo_participante(NEW.num_arbitro);
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- tabela jogo -> R3
CREATE OR REPLACE FUNCTION fn_jogo_dois_jogadores()
RETURNS TRIGGER AS $$
BEGIN
    PERFORM chk_dois_jogadores(NEW.cod_jogo);
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- tabela joga -> R3
CREATE OR REPLACE FUNCTION fn_joga_dois_jogadores()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        PERFORM chk_dois_jogadores(OLD.cod_jogo);
    END IF;
    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        PERFORM chk_dois_jogadores(NEW.cod_jogo);
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;


/* ---------------------------------------------------------------------
   Os CONSTRAINT TRIGGERS adiados
   A verificação só roda no COMMIT (ou em SET CONSTRAINTS ... IMMEDIATE).
   --------------------------------------------------------------------- */

CREATE CONSTRAINT TRIGGER trg_jogo_dois_jogadores
AFTER INSERT OR UPDATE ON jogo
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION fn_jogo_dois_jogadores();

CREATE CONSTRAINT TRIGGER trg_joga_dois_jogadores
AFTER INSERT OR UPDATE OR DELETE ON joga
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION fn_joga_dois_jogadores();

CREATE CONSTRAINT TRIGGER trg_participante_tem_jogo_part
AFTER INSERT OR UPDATE ON participante
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION fn_participante_tem_jogo_part();

CREATE CONSTRAINT TRIGGER trg_participante_tem_jogo_joga
AFTER INSERT OR UPDATE OR DELETE ON joga
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION fn_participante_tem_jogo_joga();

CREATE CONSTRAINT TRIGGER trg_participante_tem_jogo_jogo
AFTER INSERT OR UPDATE OR DELETE ON jogo
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION fn_participante_tem_jogo_jogo();

CREATE CONSTRAINT TRIGGER trg_participante_tem_acomodacao_part
AFTER INSERT OR UPDATE ON participante
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION fn_participante_tem_acomodacao_part();

CREATE CONSTRAINT TRIGGER trg_participante_tem_acomodacao_acomoda
AFTER INSERT OR UPDATE OR DELETE ON acomoda
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION fn_participante_tem_acomodacao_acomoda();

COMMIT;

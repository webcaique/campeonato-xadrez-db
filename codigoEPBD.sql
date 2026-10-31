CREATE TABLE pais (
	num_pais INTEGER PRIMARY KEY,
	nome_pais VARCHAR(50) NOT NULL,
	num_clubes INTEGER NOT NULL
);

CREATE TABLE participante (
	num_assoc INTEGER PRIMARY KEY,
	tel_contato VARCHAR(14) NOT NULL,
	endereco VARCHAR(50) NOT NULL,
	num_pais INTEGER REFERENCES pais(num_pais) NOT NULL,
	tipo CHAR NOT NULL CHECK (tipo IN ('J', 'A')),
	nivel INTEGER NOT NULL
);

CREATE TABLE campeonato (
	num_assoc INTEGER REFERENCES participante(num_assoc) NOT NULL,
	tipo_part CHAR NOT NULL CHECK (tipo IN ('J', 'A')),
	nome_camp VARCHAR(100) NOT NULL,
	PRIMARY KEY (nome_camp, num_assoc)
);

CREATE TABLE hotel (
	nome_hotel VARCHAR(50) PRIMARY KEY,
	telefone VARCHAR(14) NOT NULL,
	endereco_hotel VARCHAR(50) NOT NULL
);

CREATE TABLE salao (
	id_sal INTEGER,
	nome_hotel VARCHAR(50) REFERENCES hotel(nome_hotel),
	capacidade INTEGER NOT NULL,
	PRIMARY KEY (id_sal, nome_hotel)
);

CREATE TABLE meios (
	meio VARCHAR(50) NOT NULL,
	id_sal INTEGER,
	nome_hotel VARCHAR(50),
	PRIMARY KEY (meio, id_sal, nome_hotel),
	FOREIGN KEY (id_sal, nome_hotel) REFERENCES salao(id_sal, nome_hotel)
);

CREATE TABLE jogo (
	cod_jogo INTEGER PRIMARY KEY,
	data_jogo DATE NOT NULL,
	id_sal INTEGER,
	nome_hotel VARCHAR(50),
	num_arbitro INTEGER REFERENCES participante(num_assoc) NOT NULL,
	entr_vend INTEGER NOT NULL,
	FOREIGN KEY (id_sal, nome_hotel) REFERENCES salao(id_sal, nome_hotel)
);

CREATE TABLE joga (
	cor CHAR NOT NULL,
	num_assoc INTEGER REFERENCES participante(num_assoc),
	cod_jogo INTEGER REFERENCES jogo(cod_jogo),
	PRIMARY KEY (num_assoc, cod_jogo,
);

CREATE TABLE movimento (
	id_mov INTEGER,
	cod_jogo INTEGER REFERENCES jogo(cod_jogo),
	jogada VARCHAR(5) NOT NULL,
	comentario varchar(100) NOT NULL,
	PRIMARY KEY (id_mov, cod_jogo)
);

-- Valida quando o jogador é inserido na tabela "joga" ou é atualizado o jogador
CREATE OR REPLACE FUNCTION valida_pais_jogador()
RETURNS TRIGGER AS $$
DECLARE
    v_pais_arbitro INTEGER;
    v_pais_jogador INTEGER;
BEGIN
    -- Busca o país do árbitro do jogo
    SELECT p.num_pais INTO v_pais_arbitro
    FROM jogo j
    JOIN participante p ON j.num_arbitro = p.num_assoc
    WHERE j.cod_jogo = NEW.cod_jogo;

    -- Busca o país do jogador
    SELECT num_pais INTO v_pais_jogador
    FROM participante
    WHERE num_assoc = NEW.num_assoc;

    -- Compara os países se o jogo tiver um árbitro atribuído
    IF v_pais_arbitro IS NOT NULL AND v_pais_arbitro = v_pais_jogador THEN
        RAISE EXCEPTION 'Regra violada: O jogador % é do mesmo país do árbitro da partida.', NEW.num_assoc;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_valida_pais_jogador
BEFORE INSERT OR UPDATE ON joga
FOR EACH ROW
EXECUTE FUNCTION valida_pais_jogador();

-- Validar quanto o arbrito atualiza
CREATE OR REPLACE FUNCTION valida_pais_arbitro()
RETURNS TRIGGER AS $$
DECLARE
    v_pais_arbitro INTEGER;
    v_conflito INTEGER;
BEGIN
    IF NEW.num_arbitro IS NOT NULL THEN
        -- Busca o país do novo árbitro
        SELECT num_pais INTO v_pais_arbitro
        FROM participante
        WHERE num_assoc = NEW.num_arbitro;

        -- Verifica se existe algum jogador no jogo do mesmo país
        SELECT COUNT(*) INTO v_conflito
        FROM joga jg
        JOIN participante p ON jg.num_assoc = p.num_assoc
        WHERE jg.cod_jogo = NEW.cod_jogo
          AND p.num_pais = v_pais_arbitro;

        IF v_conflito > 0 THEN
            RAISE EXCEPTION 'Regra violada: O árbitro % é do mesmo país de um dos jogadores já cadastrados no jogo.', NEW.num_arbitro;
        END IF;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_valida_pais_arbitro
BEFORE INSERT OR UPDATE OF num_arbitro ON jogo
FOR EACH ROW
EXECUTE FUNCTION valida_pais_arbitro();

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

CREATE TABLE meios (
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

-- Verifica se o participante adicionado na tabela jogo é um árbitro e se ele é de nascinalidade difente do jogador
CREATE OR REPLACE FUNCTION fn_jogo_before()
RETURNS TRIGGER AS $$
DECLARE
    v_tipo VARCHAR(1);
    v_cap INTEGER;
    v_pais_arb INTEGER;
    v_count INTEGER;
BEGIN
    SELECT tipo INTO v_tipo FROM participante WHERE num_assoc = NEW.num_arbitro;
    IF v_tipo IS NULL OR v_tipo <> 'A' THEN
        RAISE EXCEPTION 'Participante não é árbitro (tipo A) ou inexistente.';
    END IF;

    SELECT capacidade INTO v_cap FROM salao WHERE id_sal = NEW.id_sal AND nome_hotel = NEW.nome_hotel;
    IF NEW.entr_vend > v_cap THEN
        RAISE EXCEPTION 'Entradas vendidas excedem a capacidade do salão.';
    END IF;

    SELECT num_pais INTO v_pais_arb FROM participante WHERE num_assoc = NEW.num_arbitro;
    
    SELECT COUNT(*) INTO v_count
    FROM joga j
    JOIN participante pj ON pj.num_assoc = j.num_assoc
    WHERE j.cod_jogo = NEW.cod_jogo AND pj.num_pais = v_pais_arb;

    IF v_count > 0 THEN
        RAISE EXCEPTION 'Árbitro é do mesmo país de um jogador já escalado.';
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_jogo_before
BEFORE INSERT OR UPDATE ON jogo
FOR EACH ROW EXECUTE FUNCTION fn_jogo_before();

-- Verifica se o participante é jogador e se ele é de um país diferente do árbitro
CREATE OR REPLACE FUNCTION fn_joga_before()
RETURNS TRIGGER AS $$
DECLARE
    v_tipo VARCHAR(1);
    v_pais_jog INTEGER;
    v_pais_arb INTEGER;
BEGIN
    SELECT tipo INTO v_tipo FROM participante WHERE num_assoc = NEW.num_assoc;
    IF v_tipo IS NULL OR v_tipo <> 'J' THEN
        RAISE EXCEPTION 'Participante não é jogador (tipo J).';
    END IF;

    SELECT num_pais INTO v_pais_jog FROM participante WHERE num_assoc = NEW.num_assoc;
    
    SELECT pa.num_pais INTO v_pais_arb
    FROM jogo j
    JOIN participante a ON a.num_assoc = j.num_arbitro
    JOIN pais pa ON pa.num_pais = a.num_pais
    WHERE j.cod_jogo = NEW.cod_jogo;

    IF v_pais_jog = v_pais_arb THEN
        RAISE EXCEPTION 'Jogador e árbitro do jogo são do mesmo país.';
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_joga_before
BEFORE INSERT OR UPDATE ON joga
FOR EACH ROW EXECUTE FUNCTION fn_joga_before();

-- Verifica se o Salão tem capacidade de para os ingressos (antes de atualizar)
CREATE OR REPLACE FUNCTION fn_salao_before()
RETURNS TRIGGER AS $$
DECLARE
    v_count INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_count
    FROM jogo
    WHERE id_sal = NEW.id_sal
      AND nome_hotel = NEW.nome_hotel
      AND entr_vend > NEW.capacidade;

    IF v_count > 0 THEN
        RAISE EXCEPTION 'Capacidade do salão é menor que as entradas já vendidas.';
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_salao_before
BEFORE UPDATE OF capacidade ON salao
FOR EACH ROW EXECUTE FUNCTION fn_salao_before();

-- Verifica se o jogo tem apenas dois jogadores
CREATE OR REPLACE FUNCTION fn_jogo_dois_jogadores()
RETURNS TRIGGER AS $$
DECLARE
    v_qtd INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_qtd FROM joga WHERE cod_jogo = NEW.cod_jogo;
    IF v_qtd <> 2 THEN
        RAISE EXCEPTION 'O jogo deve ter exatamente 2 jogadores cadastrados.';
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_jogo_dois_jogadores
AFTER INSERT OR UPDATE ON jogo
FOR EACH ROW EXECUTE FUNCTION fn_jogo_dois_jogadores();

CREATE OR REPLACE FUNCTION fn_joga_dois_jogadores()
RETURNS TRIGGER AS $$
DECLARE
    v_cod INTEGER;
    v_qtd INTEGER;
BEGIN
    IF TG_OP = 'DELETE' THEN
        v_cod := OLD.cod_jogo;
    ELSE
        v_cod := NEW.cod_jogo;
    END IF;

    SELECT COUNT(*) INTO v_qtd FROM joga WHERE cod_jogo = v_cod;
    IF v_qtd <> 2 THEN
        RAISE EXCEPTION 'O jogo deve ter exatamente 2 jogadores.';
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_joga_dois_jogadores
AFTER INSERT OR UPDATE OR DELETE ON joga
FOR EACH ROW EXECUTE FUNCTION fn_joga_dois_jogadores();

-- Verifica se o participante participa do jogo (como árbitro ou como jogador)
CREATE OR REPLACE FUNCTION fn_participante_tem_jogo_part()
RETURNS TRIGGER AS $$
DECLARE
    v_count_joga INTEGER;
    v_count_jogo INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_count_joga FROM joga WHERE num_assoc = NEW.num_assoc;
    SELECT COUNT(*) INTO v_count_jogo FROM jogo WHERE num_arbitro = NEW.num_assoc;

    IF v_count_joga = 0 AND v_count_jogo = 0 THEN
        RAISE EXCEPTION 'Participante deve jogar ou arbitrar pelo menos um jogo.';
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_participante_tem_jogo_part
AFTER INSERT OR UPDATE ON participante
FOR EACH ROW EXECUTE FUNCTION fn_participante_tem_jogo_part();

CREATE OR REPLACE FUNCTION fn_participante_tem_jogo_joga()
RETURNS TRIGGER AS $$
DECLARE
    v_num INTEGER;
    v_count_part INTEGER;
    v_count_joga INTEGER;
    v_count_jogo INTEGER;
BEGIN
    IF TG_OP = 'DELETE' THEN
        v_num := OLD.num_assoc;
    ELSE
        v_num := NEW.num_assoc;
    END IF;

    SELECT COUNT(*) INTO v_count_part FROM participante WHERE num_assoc = v_num;
    IF v_count_part > 0 THEN
        SELECT COUNT(*) INTO v_count_joga FROM joga WHERE num_assoc = v_num;
        SELECT COUNT(*) INTO v_count_jogo FROM jogo WHERE num_arbitro = v_num;

        IF v_count_joga = 0 AND v_count_jogo = 0 THEN
            RAISE EXCEPTION 'Participante deve jogar ou arbitrar pelo menos um jogo.';
        END IF;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_participante_tem_jogo_joga
AFTER INSERT OR UPDATE OR DELETE ON joga
FOR EACH ROW EXECUTE FUNCTION fn_participante_tem_jogo_joga();

CREATE OR REPLACE FUNCTION fn_participante_tem_jogo_jogo()
RETURNS TRIGGER AS $$
DECLARE
    v_num INTEGER;
    v_count_part INTEGER;
    v_count_joga INTEGER;
    v_count_jogo INTEGER;
BEGIN
    IF TG_OP = 'DELETE' THEN
        v_num := OLD.num_arbitro;
    ELSE
        v_num := NEW.num_arbitro;
    END IF;

    SELECT COUNT(*) INTO v_count_part FROM participante WHERE num_assoc = v_num;
    IF v_count_part > 0 THEN
        SELECT COUNT(*) INTO v_count_joga FROM joga WHERE num_assoc = v_num;
        SELECT COUNT(*) INTO v_count_jogo FROM jogo WHERE num_arbitro = v_num;

        IF v_count_joga = 0 AND v_count_jogo = 0 THEN
            RAISE EXCEPTION 'Participante deve jogar ou arbitrar pelo menos um jogo.';
        END IF;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_participante_tem_jogo_jogo
AFTER INSERT OR UPDATE OR DELETE ON jogo
FOR EACH ROW EXECUTE FUNCTION fn_participante_tem_jogo_jogo();

-- Acomodação para os participantes
CREATE OR REPLACE FUNCTION fn_participante_tem_acomodacao_part()
RETURNS TRIGGER AS $$
DECLARE
    v_count INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_count FROM acomoda WHERE num_assoc = NEW.num_assoc;
    IF v_count = 0 THEN
        RAISE EXCEPTION 'Participante deve ter pelo menos uma acomodação.';
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_participante_tem_acomodacao_part
AFTER INSERT OR UPDATE ON participante
FOR EACH ROW EXECUTE FUNCTION fn_participante_tem_acomodacao_part();

CREATE OR REPLACE FUNCTION fn_participante_tem_acomodacao_acomoda()
RETURNS TRIGGER AS $$
DECLARE
    v_num INTEGER;
    v_count_part INTEGER;
    v_count_acom INTEGER;
BEGIN
    IF TG_OP = 'DELETE' THEN
        v_num := OLD.num_assoc;
    ELSE
        v_num := NEW.num_assoc;
    END IF;

    SELECT COUNT(*) INTO v_count_part FROM participante WHERE num_assoc = v_num;
    IF v_count_part > 0 THEN
        SELECT COUNT(*) INTO v_count_acom FROM acomoda WHERE num_assoc = v_num;
        IF v_count_acom = 0 THEN
            RAISE EXCEPTION 'Participante deve ter pelo menos uma acomodação.';
        END IF;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_participante_tem_acomodacao_acomoda
AFTER INSERT OR UPDATE OR DELETE ON acomoda
FOR EACH ROW EXECUTE FUNCTION fn_participante_tem_acomodacao_acomoda();
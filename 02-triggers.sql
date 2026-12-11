-- 02_restricoes.sql
-- rodar depois do 01_tabelas.sql
--
-- R1  jogo tem exatamente 2 jogadores           (trigger adiado)
-- R2  árbitro e jogador de países diferentes    (trigger imediato)
-- R3  participante joga ou arbitra >= 1 jogo    (trigger adiado)
-- R4  entradas vendidas <= capacidade           (trigger imediato)
-- R5  jogo tem >= 1 movimento                   (trigger adiado)
-- R6  jogador não joga contra si mesmo          (já é a PK de joga no 01)
-- R7  1 jogo por dia por salão                  (UNIQUE)
-- Extra A  participante tem >= 1 acomodação     (trigger adiado)
-- Extra B  árbitro só arbitra, jogador só joga  (trigger imediato)

SET search_path TO campeonato_xadrez, public;

BEGIN;

-- limpa tudo antes pra poder rodar o arquivo de novo

-- R1
DROP TRIGGER IF EXISTS trg_r1_jogo_dois_jogadores                ON jogo;
DROP TRIGGER IF EXISTS trg_r1_joga_dois_jogadores                ON joga;
DROP TRIGGER IF EXISTS trg_jogo_dois_jogadores                   ON jogo;
DROP TRIGGER IF EXISTS trg_joga_dois_jogadores                   ON joga;

-- R2
DROP TRIGGER IF EXISTS trg_r2_arbitro_pais_joga                  ON joga;
DROP TRIGGER IF EXISTS trg_r2_arbitro_pais_jogo                  ON jogo;
DROP TRIGGER IF EXISTS trg_r2_arbitro_pais_participante          ON participante;

-- R3
DROP TRIGGER IF EXISTS trg_r3_participante_tem_jogo_part         ON participante;
DROP TRIGGER IF EXISTS trg_r3_participante_tem_jogo_joga         ON joga;
DROP TRIGGER IF EXISTS trg_r3_participante_tem_jogo_jogo         ON jogo;
DROP TRIGGER IF EXISTS trg_participante_tem_jogo_part            ON participante;
DROP TRIGGER IF EXISTS trg_participante_tem_jogo_joga            ON joga;
DROP TRIGGER IF EXISTS trg_participante_tem_jogo_jogo            ON jogo;

-- R4
DROP TRIGGER IF EXISTS trg_r4_capacidade_jogo                    ON jogo;
DROP TRIGGER IF EXISTS trg_r4_capacidade_salao                   ON salao;

-- R5
DROP TRIGGER IF EXISTS trg_r5_jogo_tem_movimento_jogo            ON jogo;
DROP TRIGGER IF EXISTS trg_r5_jogo_tem_movimento_mov             ON movimento;

-- R7
ALTER TABLE jogo DROP CONSTRAINT IF EXISTS uq_r7_um_jogo_por_dia_salao;

-- Extra A
DROP TRIGGER IF EXISTS trg_extra_participante_acomodacao_part    ON participante;
DROP TRIGGER IF EXISTS trg_extra_participante_acomodacao_acomoda ON acomoda;
DROP TRIGGER IF EXISTS trg_participante_tem_acomodacao_part      ON participante;
DROP TRIGGER IF EXISTS trg_participante_tem_acomodacao_acomoda   ON acomoda;

-- Extra B
DROP TRIGGER IF EXISTS trg_extra_papel_arbitro_jogo              ON jogo;
DROP TRIGGER IF EXISTS trg_extra_papel_jogador_joga              ON joga;
DROP TRIGGER IF EXISTS trg_extra_papel_participante              ON participante;


-- R1: jogo com exatamente 2 jogadores
-- adiado pro commit porque o jogo é inserido antes dos jogadores.
-- o FOR NO KEY UPDATE trava a linha do jogo pra duas transações
-- não passarem na checagem ao mesmo tempo.

CREATE OR REPLACE FUNCTION chk_dois_jogadores(p_cod INTEGER)
RETURNS void AS $$
DECLARE
    v_qtd INTEGER;
BEGIN
    IF p_cod IS NULL THEN
        RETURN;
    END IF;

    PERFORM 1 FROM jogo WHERE cod_jogo = p_cod FOR NO KEY UPDATE;

    -- se o jogo foi deletado não tem o que checar
    IF EXISTS (SELECT 1 FROM jogo WHERE cod_jogo = p_cod) THEN
        SELECT COUNT(*) INTO v_qtd FROM joga WHERE cod_jogo = p_cod;
        IF v_qtd <> 2 THEN
            RAISE EXCEPTION 'R1: o jogo % deve ter exatamente 2 jogadores (tem %)', p_cod, v_qtd;
        END IF;
    END IF;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION fn_r1_jogo_dois_jogadores()
RETURNS TRIGGER AS $$
BEGIN
    PERFORM chk_dois_jogadores(NEW.cod_jogo);
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION fn_r1_joga_dois_jogadores()
RETURNS TRIGGER AS $$
BEGIN
    -- no update o jogo antigo também pode ficar com número errado
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        PERFORM chk_dois_jogadores(OLD.cod_jogo);
    END IF;
    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        PERFORM chk_dois_jogadores(NEW.cod_jogo);
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE CONSTRAINT TRIGGER trg_r1_jogo_dois_jogadores
AFTER INSERT OR UPDATE ON jogo
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION fn_r1_jogo_dois_jogadores();

CREATE CONSTRAINT TRIGGER trg_r1_joga_dois_jogadores
AFTER INSERT OR UPDATE OR DELETE ON joga
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION fn_r1_joga_dois_jogadores();


-- R2: árbitro não pode ser do mesmo país dos jogadores
-- três triggers: entrada de jogador, troca de árbitro e troca de país

-- jogador entrando no jogo
CREATE OR REPLACE FUNCTION fn_r2_arbitro_pais_joga()
RETURNS TRIGGER AS $$
DECLARE
    v_pais_jog INTEGER;
    v_pais_arb INTEGER;
BEGIN
    SELECT p_jog.num_pais, p_arb.num_pais
      INTO v_pais_jog, v_pais_arb
      FROM jogo j
      JOIN participante p_arb ON p_arb.num_assoc = j.num_arbitro
      JOIN participante p_jog ON p_jog.num_assoc = NEW.num_assoc
     WHERE j.cod_jogo = NEW.cod_jogo;

    IF v_pais_jog = v_pais_arb THEN
        RAISE EXCEPTION 'R2: jogo %: jogador % é do mesmo país do árbitro (país %)',
            NEW.cod_jogo, NEW.num_assoc, v_pais_jog;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- árbitro do jogo sendo trocado
CREATE OR REPLACE FUNCTION fn_r2_arbitro_pais_jogo()
RETURNS TRIGGER AS $$
BEGIN
    IF EXISTS (
        SELECT 1
          FROM joga jg
          JOIN participante p_jog ON p_jog.num_assoc = jg.num_assoc
          JOIN participante p_arb ON p_arb.num_assoc = NEW.num_arbitro
         WHERE jg.cod_jogo = NEW.cod_jogo
           AND p_jog.num_pais = p_arb.num_pais
    ) THEN
        RAISE EXCEPTION 'R2: árbitro % não pode arbitrar o jogo % (jogador do mesmo país)',
            NEW.num_arbitro, NEW.cod_jogo;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- país de um participante sendo alterado
CREATE OR REPLACE FUNCTION fn_r2_arbitro_pais_participante()
RETURNS TRIGGER AS $$
BEGIN
    IF EXISTS (
        -- ele é árbitro
        SELECT 1
          FROM jogo j
          JOIN joga jg ON jg.cod_jogo = j.cod_jogo
          JOIN participante p_jog ON p_jog.num_assoc = jg.num_assoc
         WHERE j.num_arbitro = NEW.num_assoc
           AND p_jog.num_pais = NEW.num_pais
    ) OR EXISTS (
        -- ele é jogador
        SELECT 1
          FROM joga jg
          JOIN jogo j ON j.cod_jogo = jg.cod_jogo
          JOIN participante p_arb ON p_arb.num_assoc = j.num_arbitro
         WHERE jg.num_assoc = NEW.num_assoc
           AND p_arb.num_pais = NEW.num_pais
    ) THEN
        RAISE EXCEPTION 'R2: mudar o país do participante % causa conflito árbitro/jogador',
            NEW.num_assoc;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_r2_arbitro_pais_joga
BEFORE INSERT OR UPDATE ON joga
FOR EACH ROW EXECUTE FUNCTION fn_r2_arbitro_pais_joga();

CREATE TRIGGER trg_r2_arbitro_pais_jogo
BEFORE UPDATE OF num_arbitro ON jogo
FOR EACH ROW EXECUTE FUNCTION fn_r2_arbitro_pais_jogo();

CREATE TRIGGER trg_r2_arbitro_pais_participante
AFTER UPDATE OF num_pais ON participante
FOR EACH ROW EXECUTE FUNCTION fn_r2_arbitro_pais_participante();


-- R3: todo participante joga ou arbitra pelo menos um jogo
-- adiado, mesma ideia da R1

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
        RAISE EXCEPTION 'R3: participante % precisa jogar ou arbitrar pelo menos um jogo', p_num;
    END IF;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION fn_r3_participante_tem_jogo_part()
RETURNS TRIGGER AS $$
BEGIN
    PERFORM chk_jogo_participante(NEW.num_assoc);
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION fn_r3_participante_tem_jogo_joga()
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

CREATE OR REPLACE FUNCTION fn_r3_participante_tem_jogo_jogo()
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

CREATE CONSTRAINT TRIGGER trg_r3_participante_tem_jogo_part
AFTER INSERT OR UPDATE ON participante
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION fn_r3_participante_tem_jogo_part();

CREATE CONSTRAINT TRIGGER trg_r3_participante_tem_jogo_joga
AFTER INSERT OR UPDATE OR DELETE ON joga
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION fn_r3_participante_tem_jogo_joga();

CREATE CONSTRAINT TRIGGER trg_r3_participante_tem_jogo_jogo
AFTER INSERT OR UPDATE OR DELETE ON jogo
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION fn_r3_participante_tem_jogo_jogo();


-- R4: entradas vendidas não podem passar da capacidade do salão
-- checa no jogo e também no salão (caso reduzam a capacidade depois)

CREATE OR REPLACE FUNCTION fn_r4_capacidade_jogo()
RETURNS TRIGGER AS $$
DECLARE
    v_cap INTEGER;
BEGIN
    SELECT capacidade
      INTO v_cap
      FROM salao
     WHERE id_sal = NEW.id_sal
       AND nome_hotel = NEW.nome_hotel;

    IF NEW.entr_vend > v_cap THEN
        RAISE EXCEPTION 'R4: % entradas vendidas, mas o salão % (hotel %) comporta só %',
            NEW.entr_vend, NEW.id_sal, NEW.nome_hotel, v_cap;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION fn_r4_capacidade_salao()
RETURNS TRIGGER AS $$
BEGIN
    IF EXISTS (
        SELECT 1
          FROM jogo
         WHERE id_sal = NEW.id_sal
           AND nome_hotel = NEW.nome_hotel
           AND entr_vend > NEW.capacidade
    ) THEN
        RAISE EXCEPTION 'R4: não dá pra reduzir o salão % (hotel %) para %, já tem jogo com mais entradas vendidas',
            NEW.id_sal, NEW.nome_hotel, NEW.capacidade;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_r4_capacidade_jogo
BEFORE INSERT OR UPDATE OF entr_vend, id_sal, nome_hotel ON jogo
FOR EACH ROW EXECUTE FUNCTION fn_r4_capacidade_jogo();

CREATE TRIGGER trg_r4_capacidade_salao
BEFORE UPDATE OF capacidade ON salao
FOR EACH ROW EXECUTE FUNCTION fn_r4_capacidade_salao();


-- R5: todo jogo tem pelo menos um movimento
-- adiado pelo mesmo motivo da R1 (jogo entra antes dos movimentos)

CREATE OR REPLACE FUNCTION chk_jogo_tem_movimento(p_cod INTEGER)
RETURNS void AS $$
BEGIN
    IF p_cod IS NULL THEN
        RETURN;
    END IF;

    PERFORM 1 FROM jogo WHERE cod_jogo = p_cod FOR NO KEY UPDATE;

    IF EXISTS (SELECT 1 FROM jogo WHERE cod_jogo = p_cod)
       AND NOT EXISTS (SELECT 1 FROM movimento WHERE cod_jogo = p_cod) THEN
        RAISE EXCEPTION 'R5: o jogo % precisa ter pelo menos um movimento', p_cod;
    END IF;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION fn_r5_jogo_tem_movimento_jogo()
RETURNS TRIGGER AS $$
BEGIN
    PERFORM chk_jogo_tem_movimento(NEW.cod_jogo);
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION fn_r5_jogo_tem_movimento_mov()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        PERFORM chk_jogo_tem_movimento(OLD.cod_jogo);
    END IF;
    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        PERFORM chk_jogo_tem_movimento(NEW.cod_jogo);
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE CONSTRAINT TRIGGER trg_r5_jogo_tem_movimento_jogo
AFTER INSERT OR UPDATE ON jogo
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION fn_r5_jogo_tem_movimento_jogo();

CREATE CONSTRAINT TRIGGER trg_r5_jogo_tem_movimento_mov
AFTER INSERT OR UPDATE OR DELETE ON movimento
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION fn_r5_jogo_tem_movimento_mov();


-- R6: jogador não joga contra si mesmo
-- não precisa de código aqui, a PK (num_assoc, cod_jogo) de joga
-- já impede o mesmo participante duas vezes no mesmo jogo


-- R7: só 1 jogo por dia em cada salão

ALTER TABLE jogo
    ADD CONSTRAINT uq_r7_um_jogo_por_dia_salao
    UNIQUE (data_jogo, id_sal, nome_hotel);


-- Extra A: todo participante tem pelo menos uma acomodação

CREATE OR REPLACE FUNCTION chk_acomodacao(p_num INTEGER)
RETURNS void AS $$
BEGIN
    IF p_num IS NULL THEN
        RETURN;
    END IF;

    PERFORM 1 FROM participante WHERE num_assoc = p_num FOR NO KEY UPDATE;

    IF EXISTS (SELECT 1 FROM participante WHERE num_assoc = p_num)
       AND NOT EXISTS (SELECT 1 FROM acomoda WHERE num_assoc = p_num) THEN
        RAISE EXCEPTION 'Extra A: participante % precisa ter pelo menos uma acomodação', p_num;
    END IF;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION fn_extra_acomodacao_part()
RETURNS TRIGGER AS $$
BEGIN
    PERFORM chk_acomodacao(NEW.num_assoc);
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION fn_extra_acomodacao_acomoda()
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

CREATE CONSTRAINT TRIGGER trg_extra_participante_acomodacao_part
AFTER INSERT OR UPDATE ON participante
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION fn_extra_acomodacao_part();

CREATE CONSTRAINT TRIGGER trg_extra_participante_acomodacao_acomoda
AFTER INSERT OR UPDATE OR DELETE ON acomoda
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION fn_extra_acomodacao_acomoda();


-- Extra B: árbitro (tipo 'A') só arbitra e jogador (tipo 'J') só joga

CREATE OR REPLACE FUNCTION fn_extra_papel_arbitro_jogo()
RETURNS TRIGGER AS $$
DECLARE
    v_tipo CHAR;
BEGIN
    SELECT tipo INTO v_tipo FROM participante WHERE num_assoc = NEW.num_arbitro;
    IF v_tipo <> 'A' THEN
        RAISE EXCEPTION 'Extra B: participante % não é árbitro (tipo %), não pode arbitrar o jogo %',
            NEW.num_arbitro, v_tipo, NEW.cod_jogo;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION fn_extra_papel_jogador_joga()
RETURNS TRIGGER AS $$
DECLARE
    v_tipo CHAR;
BEGIN
    SELECT tipo INTO v_tipo FROM participante WHERE num_assoc = NEW.num_assoc;
    IF v_tipo <> 'J' THEN
        RAISE EXCEPTION 'Extra B: participante % não é jogador (tipo %), não pode jogar o jogo %',
            NEW.num_assoc, v_tipo, NEW.cod_jogo;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION fn_extra_papel_participante()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.tipo = 'A' AND EXISTS (SELECT 1 FROM joga WHERE num_assoc = NEW.num_assoc) THEN
        RAISE EXCEPTION 'Extra B: participante % já joga, não pode virar árbitro', NEW.num_assoc;
    END IF;
    IF NEW.tipo = 'J' AND EXISTS (SELECT 1 FROM jogo WHERE num_arbitro = NEW.num_assoc) THEN
        RAISE EXCEPTION 'Extra B: participante % já arbitra, não pode virar jogador', NEW.num_assoc;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_extra_papel_arbitro_jogo
BEFORE INSERT OR UPDATE OF num_arbitro ON jogo
FOR EACH ROW EXECUTE FUNCTION fn_extra_papel_arbitro_jogo();

CREATE TRIGGER trg_extra_papel_jogador_joga
BEFORE INSERT OR UPDATE OF num_assoc ON joga
FOR EACH ROW EXECUTE FUNCTION fn_extra_papel_jogador_joga();

CREATE TRIGGER trg_extra_papel_participante
BEFORE UPDATE OF tipo ON participante
FOR EACH ROW EXECUTE FUNCTION fn_extra_papel_participante();


COMMIT;
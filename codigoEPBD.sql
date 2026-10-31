CREATE TABLE pais (
	num_pais INTEGER PRIMARY KEY NOT NULL,
	nome_pais VARCHAR(50) NOT NULL,
	num_clubes INTEGER NOT NULL
);

CREATE TABLE participante (
	num_assoc INTEGER PRIMARY KEY,
	tel_contato VARCHAR(14) NOT NULL,
	endereco VARCHAR(50) NOT NULL,
	num_pais INTEGER REFERENCES pais(num_pais) NOT NULL,
	tipo CHAR NOT NULL,
	nivel INTEGER NOT NULL
);

CREATE TABLE campeonato (
	num_assoc INTEGER REFERENCES participante(num_assoc) NOT NULL,
	tipo_part VARCHAR(10) NOT NULL,
	nome_camp VARCHAR(50) NOT NULL,
	PRIMARY KEY (nome_camp, num_assoc)
);

CREATE TABLE hotel (
	nome_hotel VARCHAR(50) PRIMARY KEY,
	telefone VARCHAR(14) NOT NULL,
	endereco_hotel VARCHAR(50) NOT NULL
);

CREATE TABLE salao (
	id_sal INTEGER,
	nome_hotel VARCHAR(50) REFERENCES hotel(nome_hotel) NOT NULL,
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
	num_arbitro INTEGER REFERENCES participante(num_assoc),
	entr_vend INTEGER NOT NULL,
	FOREIGN KEY (id_sal, nome_hotel) REFERENCES salao(id_sal, nome_hotel)
);

CREATE TABLE joga (
	cor CHAR NOT NULL,
	num_assoc INTEGER REFERENCES participante(num_assoc),
	cod_jogo INTEGER REFERENCES jogo(cod_jogo)
);

CREATE TABLE movimento (
	id_mov INTEGER,
	cod_jogo INTEGER REFERENCES jogo(cod_jogo),
	jogada VARCHAR(5) NOT NULL,
	comentario varchar(100),
	PRIMARY KEY (id_mov, cod_jogo)
);

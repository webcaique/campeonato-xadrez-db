# Campeonato de Xadrez — Banco de Dados (SQL / PostgreSQL)

Banco de dados relacional desenvolvido em **PostgreSQL** para o gerenciamento de um campeonato de xadrez, como projeto da disciplina de **Banco de Dados I**.

O projeto cobre a criação do esquema, regras de integridade com **triggers** (imediatos e adiados), carga de dados de exemplo, consultas SQL e testes de violação de restrições.

## Estrutura do Projeto

| Arquivo | Descrição |
| --- | --- |
| `01-tables.sql` | Cria o schema `campeonato_xadrez` e as tabelas (`pais`, `participante`, `campeonato`, `hotel`, `acomoda`, `salao`, `meio`, `jogo`, `joga`, `movimento`) com `PK`, `FK`, `CHECK` e `UNIQUE`. |
| `02-triggers.sql` | Implementa as restrições de integridade em PL/pgSQL (incluindo `CONSTRAINT TRIGGER ... DEFERRABLE INITIALLY DEFERRED`). |
| `03-inserts.sql` | Popula o banco com dados de exemplo (países, hotéis, salões, meios de transmissão, participantes, histórico de campeonatos, acomodações, jogos e movimentos). |
| `04-selects.sql` | Contém as 5 consultas SQL solicitadas pelo enunciado. |
| `05-inserts-errors.sql` | Executa testes negativos usando blocos `DO $$ ... EXCEPTION` para validar as restrições sem alterar os dados válidos. |

## Regras de Integridade Implementadas

- **R1:** Todo jogo deve ter exatamente 2 jogadores *(trigger adiado)*.
- **R2:** Um árbitro não pode arbitrar jogos de jogadores do mesmo país *(trigger imediato)*.
- **R3:** Todo participante (jogador ou árbitro) deve participar de pelo menos 1 jogo *(trigger adiado)*.
- **R4:** O número de entradas vendidas não pode ultrapassar a capacidade do salão *(trigger imediato)*.
- **R5:** Todo jogo deve ter pelo menos 1 movimento *(trigger adiado)*.
- **R6:** Um jogador não pode jogar contra si mesmo *(chave primária de `joga`)*.
- **R7:** Apenas um jogo por dia em cada salão *(`UNIQUE` em `jogo`)*.
- **Extras:** Todo participante deve ter pelo menos 1 acomodação *(trigger adiado)* e árbitros só arbitram / jogadores só jogam *(trigger imediato)*.

## Consultas SQL (`04-selects.sql`)

1. Hotel onde mais jogos foram realizados e a quantidade total (tratando empates).
2. Árbitros (nome e país) que arbitraram jogos com jogadores do Brasil.
3. Jogadores que atuaram apenas em jogos localizados em hotéis onde estavam hospedados na data da partida.
4. Participantes que já foram jogadores e árbitros considerando todos os campeonatos.
5. Programação completa dos jogos por hotel, ordenada por data e salão, com jogadores (país e cor da peça) e árbitro (país).

## Como Executar

No PostgreSQL (`psql` ou DBeaver), execute os scripts na ordem:

```bash
psql -U <usuario> -d <banco> -f 01-tables.sql
psql -U <usuario> -d <banco> -f 02-triggers.sql
psql -U <usuario> -d <banco> -f 03-inserts.sql
psql -U <usuario> -d <banco> -f 04-selects.sql
psql -U <usuario> -d <banco> -f 05-inserts-errors.sql
```

> Os scripts `02-triggers.sql` e `03-inserts.sql` podem ser executados novamente com segurança, pois fazem a limpeza prévia antes de recriar/recarregar os objetos.

## Licença

Este projeto está sob a licença [MIT](LICENSE).

# ⚽ Olho no Lance

O **Olho no Lance** é uma plataforma de gerenciamento e análise de dados futebolísticos, desenvolvida para centralizar informações sobre jogadores, clubes, contratos, transferências, desempenho e conquistas.

O sistema integra um banco de dados relacional PostgreSQL a uma aplicação interativa desenvolvida em Python, permitindo consultar, visualizar e gerenciar informações por meio de uma interface gráfica.

## Objetivos

- Centralizar informações relacionadas ao mercado do futebol.
- Facilitar a análise e a comparação de desempenho entre jogadores.
- Organizar históricos de contratos, transferências e conquistas.
- Garantir a integridade e a consistência das informações armazenadas.
- Disponibilizar diferentes níveis de acesso ao sistema.

## Funcionalidades

### Dashboard

- Visão geral dos registros cadastrados.
- Indicadores quantitativos de jogadores, clubes, transferências e conquistas.
- Ranking de valores de mercado.
- Gráficos interativos.

### Jogadores

- Catálogo de jogadores com pesquisa por nome.
- Ficha individual dos atletas.
- Informações pessoais e profissionais.
- Avaliações técnicas representadas por gráficos de radar.
- Histórico de desempenho e estatísticas por temporada.

### Clubes

- Visualização dos clubes cadastrados.
- Histórico de investimentos em transferências.
- Quantidade de contratações registradas.

### Estatísticas

- Rankings de gols e assistências.
- Comparação de valores de mercado.
- Comparação de atributos técnicos, como velocidade, finalização, passe, drible, defesa e físico.

### Contratos e transferências

- Consulta de vínculos contratuais entre jogadores e clubes.
- Histórico de transferências.
- Visualização dos valores negociados.
- Identificação dos clubes de origem e destino.

### Conquistas

- Histórico de premiações individuais.
- Histórico de títulos coletivos.
- Agrupamento de conquistas por jogador.
- Exibição da quantidade de títulos e dos respectivos anos.

### Gerenciamento de registros

- Inserção de novos registros.
- Consulta de informações armazenadas.
- Atualização de registros nas relações compatíveis.
- Remoção de registros respeitando as restrições do banco de dados.
- Exportação de tabelas e resultados de consultas em formato CSV.

## Tecnologias utilizadas

| Tecnologia | Finalidade |
|---|---|
| Python | Desenvolvimento da aplicação |
| PostgreSQL | Sistema gerenciador de banco de dados |
| Streamlit | Interface gráfica e interativa |
| Psycopg 3 | Comunicação entre Python e PostgreSQL |
| Pandas | Manipulação e organização dos dados |
| Plotly | Construção de gráficos interativos |
| SQL | Consultas e gerenciamento do banco de dados |
| CSS | Personalização da interface |

## Banco de dados

O sistema utiliza um banco de dados relacional composto por 12 tabelas, organizadas para representar diferentes aspectos do universo futebolístico.

| Relação | Descrição |
|---|---|
| jogador | Informações dos jogadores |
| jogador_posicao | Posições desempenhadas pelos jogadores |
| clube | Informações dos clubes |
| contrato | Vínculos contratuais |
| transferencia | Movimentações entre clubes |
| registro_desempenho | Registros de desempenho dos atletas |
| avaliacao | Avaliações de atributos técnicos |
| estatistica | Estatísticas por temporada |
| conquista | Informações gerais das conquistas |
| premiacao_individual | Premiações individuais |
| titulo_coletivo | Títulos coletivos |
| jogador_conquista | Associação entre jogadores e conquistas |

### Recursos do banco de dados

O projeto utiliza diferentes recursos do PostgreSQL:

- Chaves primárias simples e compostas.
- Chaves estrangeiras.
- Restrições de integridade.
- Relacionamentos entre entidades.
- Especialização e generalização de entidades.
- Consultas com INNER JOIN e LEFT JOIN.
- Funções de agregação.
- Subconsultas.
- Agrupamentos e filtros.
- Visões (Views).
- Procedimentos armazenados (Stored Procedures).
- Gatilhos (Triggers).
- Transações.
- Controle de usuários e permissões.

### Visão consolidada dos jogadores

A visão `vw_ficha_jogador` reúne informações provenientes de diferentes relações do banco de dados, permitindo consultar de maneira centralizada:

- Nome e nacionalidade.
- Posições.
- Clubes vinculados por contratos vigentes.
- Valor de mercado.
- Total de jogos, gols e assistências.
- Média das avaliações técnicas.
- Histórico agregado de transferências.
- Quantidade de títulos e premiações.

### Procedimentos armazenados

O procedimento `atualizar_valor_mercado` permite atualizar o valor de mercado de um jogador, aplicando validações diretamente no banco de dados.

### Gatilhos

Os gatilhos são utilizados para garantir regras de negócio e preservar a consistência dos registros.

Entre as validações implementadas estão:

- Impedir transferências com datas anteriores ao nascimento do jogador.
- Garantir a consistência das especializações de registros de desempenho.
- Garantir a consistência das especializações de conquistas.

## Controle de acesso

A autenticação é realizada diretamente pelo PostgreSQL, utilizando as credenciais fornecidas na interface.

O sistema possui dois perfis de acesso:

| Permissão | Administrador | Somente leitura |
|---|---|---|
| Consultar registros | Sim | Sim |
| Visualizar gráficos | Sim | Sim |
| Exportar dados | Sim | Sim |
| Inserir registros | Sim | Não |
| Atualizar registros | Sim | Não |
| Remover registros | Sim | Não |

Os usuários utilizados são:

- `olho_admin`: responsável pelo gerenciamento do banco de dados da aplicação.
- `olho_leitura`: destinado exclusivamente à consulta de informações.

As permissões são controladas pelo próprio PostgreSQL, independentemente das restrições apresentadas pela interface.

## Arquitetura do sistema

A aplicação é organizada em três componentes principais:

**Interface gráfica:** desenvolvida com Streamlit, responsável pela interação com o usuário e pela apresentação das informações.

**Aplicação:** desenvolvida em Python, responsável pelo processamento dos dados, construção dos comandos SQL e comunicação com o banco.

**Banco de dados:** implementado em PostgreSQL, responsável pelo armazenamento, gerenciamento e validação das informações.

A comunicação entre a aplicação e o banco de dados é realizada utilizando Psycopg, com consultas parametrizadas para evitar a inserção direta de valores fornecidos pelo usuário nos comandos SQL.

## Estrutura do projeto

    Olho-no-Lance/
    |
    |-- .streamlit/
    |   |-- config.toml
    |
    |-- database/
    |   |-- schema_and_data.sql
    |   |-- queries_and_views.sql
    |   |-- procedures_triggers_roles.sql
    |   |-- database_backup.sql
    |
    |-- app.py
    |-- crud.py
    |-- visual.py
    |-- consultas.json
    |-- style.css
    |-- requirements.txt
    |-- README.md

### Organização dos arquivos

| Arquivo | Responsabilidade |
|---|---|
| app.py | Aplicação principal, autenticação, navegação e consultas |
| crud.py | Operações de inserção, atualização e remoção |
| visual.py | Componentes visuais da aplicação |
| consultas.json | Armazenamento das consultas SQL |
| style.css | Estilização da interface |
| requirements.txt | Dependências do projeto |
| schema_and_data.sql | Criação e população das tabelas |
| queries_and_views.sql | Consultas SQL e criação de visões |
| procedures_triggers_roles.sql | Procedimentos, gatilhos e permissões |
| database_backup.sql | Backup completo do banco de dados |

## Instalação e execução

### Pré-requisitos

- Python 3.
- PostgreSQL.
- Git (opcional).
- pgAdmin 4 (opcional).

### 1. Obtenção do projeto

Clone o repositório pelo Git ou utilize a opção **Code > Download ZIP** disponibilizada pelo GitHub.

Abra a pasta do projeto em um terminal.

### 2. Criação do ambiente virtual

    python -m venv .venv

No Windows:

    .\.venv\Scripts\Activate.ps1

No Linux ou macOS:

    source .venv/bin/activate

### 3. Instalação das dependências

    pip install -r requirements.txt

### 4. Configuração do banco de dados

Crie um banco de dados PostgreSQL denominado `olhonolance`.

Para configurar o banco a partir dos scripts SQL, execute os arquivos na seguinte ordem:

1. `schema_and_data.sql`
2. `queries_and_views.sql`
3. `procedures_triggers_roles.sql`

Configure os usuários e suas respectivas senhas antes de utilizar a aplicação.

Alternativamente, o arquivo `database_backup.sql` pode ser utilizado para restaurar o banco completo. Nesse caso, os usuários necessários devem ser configurados previamente, conforme as permissões e propriedades presentes no backup.

Não execute os scripts de criação e população novamente sobre um banco já restaurado.

### 5. Inicialização da aplicação

    streamlit run app.py

A aplicação estará disponível, por padrão, no endereço:

    http://localhost:8501

### 6. Acesso à plataforma

Na tela de login, informe os dados de conexão com o PostgreSQL.

| Campo | Valor padrão |
|---|---|
| Servidor | localhost |
| Porta | 5432 |
| Banco de dados | olhonolance |
| Usuário | olho_admin ou olho_leitura |
| Senha | Senha configurada no PostgreSQL |

## Segurança e integridade

O projeto utiliza mecanismos para preservar a segurança e a consistência das informações:

- Autenticação diretamente pelo banco de dados.
- Separação de permissões entre administradores e usuários de leitura.
- Consultas parametrizadas.
- Validação de chaves estrangeiras.
- Restrições de integridade.
- Confirmação antes da remoção de registros.
- Transações para operações envolvendo múltiplas relações.
- Tratamento de erros retornados pelo PostgreSQL.

## Considerações sobre os dados

Os dados futebolísticos presentes no projeto possuem finalidade acadêmica e demonstrativa. Algumas informações, como valores de mercado, avaliações técnicas e estatísticas, podem representar estimativas e não necessariamente correspondem a informações oficiais ou atualizadas.

## Contexto acadêmico

Projeto desenvolvido no contexto da disciplina de Banco de Dados da Universidade Federal do Ceará (UFC), com o objetivo de aplicar conceitos de modelagem relacional, desenvolvimento de consultas SQL, integridade de dados e integração entre aplicações e sistemas gerenciadores de banco de dados.

---

**Olho no Lance — Football Intelligence**

Universidade Federal do Ceará | 2026

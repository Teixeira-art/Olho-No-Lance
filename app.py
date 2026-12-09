
import streamlit as st
import json
from pathlib import Path
from crud import manage
import psycopg
import pandas as pd
import plotly.express as px
import plotly.graph_objects as go
import visual as ui


# ==========================================
# CONFIGURAÇÃO DA APLICAÇÃO
# ==========================================

st.set_page_config(
    page_title="Olho no Lance",
    page_icon="⚽",
    layout="wide",
    initial_sidebar_state="expanded"
)

ui.aplicar_estilo()

S = "olho_no_lance."


# ==========================================
# CONEXÃO COM O POSTGRESQL
# ==========================================

def connect():
    return psycopg.connect(
        **st.session_state["db"],
        connect_timeout=5
    )


def query(sql, params=()):

    with connect() as conn, conn.cursor() as cur:

        cur.execute(
            "SET LOCAL search_path TO olho_no_lance, pg_catalog"
        )

        cur.execute(sql, params)

        return pd.DataFrame(
            cur.fetchall(),
            columns=[c.name for c in cur.description]
        )


def execute(sql, params):

    with connect() as conn, conn.cursor() as cur:

        cur.execute(sql, params)


# ==========================================
# EXIBIÇÃO DE TABELAS
# ==========================================

def table(df):

    exibicao = df.rename(columns=ui.label)

    st.dataframe(
        exibicao,
        use_container_width=True,
        hide_index=True,
        row_height=42
    )


# ==========================================
# GRÁFICOS
# ==========================================

def conquistas_compactas(df, individual=False):
    from html import escape

    if df.empty:
        st.info("Nenhuma conquista cadastrada.")
        return

    icone = "🏅" if individual else "🏆"
    cor = "#e5bc64" if individual else "#39e58c"
    linhas = []
    for _, item in df.iterrows():
        nome = escape(str(item["conquista"]))
        anos = escape(str(item["anos"])) if pd.notna(item["anos"]) else ""
        quantidade = int(item["quantidade"])
        linhas.append(
            f'<div style="display:flex;align-items:center;gap:12px;padding:10px 4px;border-bottom:1px solid #263a30;">'
            f'<span style="font-size:18px;">{icone}</span>'
            f'<div style="flex:1;min-width:0;"><div style="font-size:14px;font-weight:600;">{nome}</div>'
            f'<div style="font-size:11px;color:#91a59b;">{anos}</div></div>'
            f'<span style="color:{cor};font-weight:700;white-space:nowrap;">{quantidade}×</span></div>'
        )
    st.markdown("".join(linhas), unsafe_allow_html=True)


def grafico_ranking(df, metric, titulo):

    if df.empty:
        st.info("Nenhum registro encontrado.")
        return

    dados = df.copy()

    dados[metric] = pd.to_numeric(
        dados[metric],
        errors="coerce"
    )

    dados = dados.dropna(subset=[metric])

    if dados.empty:
        st.info("Não existem valores disponíveis para este gráfico.")
        return

    fig = px.bar(
        dados,
        x=metric,
        y="jogador",
        orientation="h",
        title=titulo,
        template="plotly_dark",
        labels={
            metric: ui.label(metric),
            "jogador": "Jogador"
        }
    )

    fig.update_traces(
        marker_color="#39e58c",
        marker_line_width=0,
        hovertemplate=(
            "%{y}<br>"
            + ui.label(metric)
            + ": %{x:,.2f}<extra></extra>"
        )
    )

    fig.update_yaxes(
        categoryorder="array",
        categoryarray=dados["jogador"].tolist(),
        autorange="reversed",
        title=None
    )

    fig.update_xaxes(
        title=ui.label(metric),
        showgrid=True
    )

    fig.update_layout(
        height=max(420, min(850, len(dados) * 30)),
        bargap=0.30,
        showlegend=False
    )

    if len(dados) > 15:

        fig.update_yaxes(
            autorange=False,
            range=[14.5, -0.5]
        )

        st.caption(
            "Use o zoom e o deslocamento do gráfico "
            "para explorar os demais jogadores."
        )

    st.plotly_chart(
        ui.estilizar_grafico(fig),
        use_container_width=True,
        config={
            "displaylogo": False,
            "scrollZoom": True
        }
    )


# ==========================================
# TELA DE LOGIN
# ==========================================

if "db" not in st.session_state:

    ui.hero(
        "O futebol em números.",
        "Explore jogadores, clubes, desempenho "
        "e o mercado de transferências.",
        "⚽ OLHO NO LANCE"
    )

    esquerda, centro, direita = st.columns([1, 2, 1])

    with centro:

        ui.secao(
            "Bem-vindo",
            "Entre com suas credenciais para acessar a plataforma."
        )

        with st.form("login"):

            host = st.text_input(
                "Servidor",
                "localhost"
            )

            port = st.number_input(
                "Porta",
                min_value=1,
                max_value=65535,
                value=5432
            )

            db = st.text_input(
                "Banco de dados",
                "olhonolance"
            )

            user = st.selectbox(
                "Usuário",
                [
                    "olho_leitura",
                    "olho_admin"
                ]
            )

            password = st.text_input(
                "Senha",
                type="password"
            )

            entrar = st.form_submit_button(
                "Entrar na plataforma",
                type="primary",
                use_container_width=True
            )

            if entrar:

                try:

                    config = dict(
                        host=host,
                        port=int(port),
                        dbname=db,
                        user=user,
                        password=password
                    )

                    with psycopg.connect(
                        **config,
                        connect_timeout=5
                    ) as conn, conn.cursor() as cur:

                        cur.execute(
                            "SELECT count(*) "
                            "FROM olho_no_lance.jogador"
                        )

                    st.session_state["db"] = config

                    st.rerun()

                except psycopg.Error as e:

                    st.error(
                        f"Não foi possível conectar: {e}"
                    )

    ui.rodape()

    st.stop()


# ==========================================
# CONTROLE DE PERMISSÕES
# ==========================================

admin = (
    st.session_state["db"]["user"] == "olho_admin"
)


# ==========================================
# MENU LATERAL
# ==========================================

st.sidebar.markdown(
    """
    <div style="
        padding: 20px 0;
        margin-bottom: 20px;
        border-bottom: 1px solid #263a30;
    ">
        <div style="
            font-size: 34px;
            margin-bottom: 8px;
        ">
            ⚽
        </div>
        <div style="
            color: #f1f5f3;
            font-size: 24px;
            font-weight: 850;
            letter-spacing: -1px;
        ">
            OLHO NO
            <span style="color:#39e58c">
                LANCE
            </span>
        </div>
        <div style="
            color: #91a59b;
            font-size: 10px;
            letter-spacing: 2px;
            margin-top: 6px;
        ">
            FOOTBALL INTELLIGENCE
        </div>
    </div>
    """,
    unsafe_allow_html=True
)


perfil = (
    "Administrador"
    if admin
    else "Somente leitura"
)

st.sidebar.markdown(
    f"""
    <div style="
        background:#20332b;
        border:1px solid #304b3c;
        border-radius:10px;
        padding:12px;
        margin-bottom:20px;
    ">
        <div style="
            color:#91a59b;
            font-size:10px;
            letter-spacing:1px;
        ">
            PERFIL DE ACESSO
        </div>
        <div style="
            color:#39e58c;
            font-weight:700;
            margin-top:5px;
        ">
            {perfil}
        </div>
    </div>
    """,
    unsafe_allow_html=True
)


# ==========================================
# OPÇÕES DE NAVEGAÇÃO
# ==========================================

paginas = [
    "Dashboard",
    "Jogadores",
    "Clubes",
    "Estatísticas",
    "Contratos",
    "Transferências",
    "Conquistas",
    "Tabelas",
    "Consultas da etapa 6"
]

if admin:

    paginas += [
        "Administração",
        "Gerenciar registros"
    ]


icones = {
    "Dashboard": "▦",
    "Jogadores": "⚽",
    "Clubes": "🛡️",
    "Estatísticas": "📊",
    "Contratos": "📄",
    "Transferências": "🔄",
    "Conquistas": "🏆",
    "Tabelas": "▤",
    "Consultas da etapa 6": "🔎",
    "Administração": "⚙️",
    "Gerenciar registros": "✏️"
}


page = st.sidebar.radio(
    "NAVEGAÇÃO",
    paginas,
    format_func=lambda p: f"{icones.get(p, '')}  {p}"
)

st.sidebar.divider()

if st.sidebar.button(
    "Sair da plataforma",
    use_container_width=True
):

    del st.session_state["db"]

    st.rerun()


st.sidebar.markdown(
    """
    <div style="
        text-align:center;
        color:#91a59b;
        font-size:11px;
        margin-top:20px;
    ">
        OLHO NO LANCE 4.0
        <br>
        Universidade Federal do Ceará
        <br>
        2026
    </div>
    """,
    unsafe_allow_html=True
)


# ==========================================
# CABEÇALHOS DAS PÁGINAS
# ==========================================

cabecalhos = {

    "Dashboard": (
        "O futebol em números.",
        "Uma visão geral dos jogadores, clubes "
        "e do mercado de transferências.",
        "VISÃO GERAL"
    ),

    "Jogadores": (
        "Explore os talentos.",
        "Conheça os atletas, suas características "
        "e seus números dentro de campo.",
        "CENTRAL DE JOGADORES"
    ),

    "Clubes": (
        "Os gigantes do futebol.",
        "Explore os clubes cadastrados e seus "
        "investimentos no mercado.",
        "CENTRAL DE CLUBES"
    ),

    "Estatísticas": (
        "Desempenho em números.",
        "Analise os rankings e os principais "
        "indicadores dos jogadores.",
        "ANÁLISE DE DESEMPENHO"
    ),

    "Contratos": (
        "Além das quatro linhas.",
        "Acompanhe os vínculos contratuais "
        "entre jogadores e clubes.",
        "CENTRAL DE CONTRATOS"
    ),

    "Transferências": (
        "O mercado em movimento.",
        "Acompanhe as movimentações de jogadores "
        "entre os clubes.",
        "MERCADO DE TRANSFERÊNCIAS"
    ),

    "Conquistas": (
        "Histórias de campeões.",
        "Conheça as premiações individuais "
        "e os títulos coletivos.",
        "GALERIA DE CONQUISTAS"
    ),

    "Tabelas": (
        "Central de dados.",
        "Consulte e exporte as informações "
        "armazenadas no PostgreSQL.",
        "BANCO DE DADOS"
    ),

    "Consultas da etapa 6": (
        "Inteligência em SQL.",
        "Explore as consultas desenvolvidas "
        "nas etapas anteriores do projeto.",
        "CONSULTAS E VISÕES"
    ),

    "Administração": (
        "Controle da plataforma.",
        "Gerencie valores de mercado "
        "e registre novas transferências.",
        "ÁREA ADMINISTRATIVA"
    ),

    "Gerenciar registros": (
        "Gerenciamento de dados.",
        "Realize operações de cadastro "
        "e gerenciamento dos registros.",
        "ÁREA ADMINISTRATIVA"
    )
}


ui.hero(*cabecalhos[page])


name = (
    "concat_ws(' ', "
    "j.primeiro_nome,"
    "j.nome_do_meio,"
    "j.ultimo_nome)"
)


# ==========================================
# CONTEÚDO PRINCIPAL
# ==========================================

try:

    # ======================================
    # DASHBOARD
    # ======================================

    if page == "Dashboard":

        cols = st.columns(4)

        tabelas = [
            "jogador",
            "clube",
            "transferencia",
            "conquista"
        ]

        nomes = [
            "⚽ Jogadores",
            "🛡️ Clubes",
            "🔄 Transferências",
            "🏆 Conquistas"
        ]

        for col, t, titulo in zip(
            cols,
            tabelas,
            nomes
        ):

            quantidade = query(
                f"SELECT count(*) AS n FROM {S}{t}"
            ).iloc[0, 0]

            col.metric(
                titulo,
                int(quantidade)
            )

        df = query(
            f"""
            SELECT
                jogador,
                valor_mercado,
                total_gols,
                total_assistencias,
                nota_media
            FROM {S}vw_ficha_jogador
            ORDER BY valor_mercado DESC
            """
        )

        ui.secao(
            "Panorama do mercado",
            "Valores de mercado dos jogadores cadastrados."
        )

        esquerda, direita = st.columns([3, 2])

        with esquerda:

            grafico_ranking(
                df,
                "valor_mercado",
                "Valores de mercado"
            )

        with direita:

            ui.secao(
                "Elite do mercado",
                "Os cinco jogadores mais valiosos."
            )

            ui.ranking(
                df.head(5),
                "valor_mercado"
            )


    # ======================================
    # JOGADORES
    # ======================================

    elif page == "Jogadores":

        df = query(
            f"""
            SELECT *
            FROM {S}vw_ficha_jogador
            ORDER BY jogador
            """
        )

        term = st.text_input(
            "Pesquisar jogador",
            placeholder="Digite o nome de um jogador..."
        )

        filtered = df[
            df.jogador.str.contains(
                term,
                case=False,
                regex=False,
                na=False
            )
        ]

        ui.secao(
            "Catálogo de jogadores",
            "Explore os atletas disponíveis na plataforma."
        )

        ui.players(filtered)

        if not filtered.empty:

            ui.secao(
                "Ficha individual",
                "Selecione um atleta para visualizar seus dados."
            )

            ids = dict(
                zip(
                    filtered.id_jogador,
                    filtered.jogador
                )
            )

            pid = st.selectbox(
                "Selecionar jogador",
                list(ids),
                format_func=ids.get
            )

            p = query(
                f"""
                SELECT *,
                    extract(
                        year FROM age(data_nascimento)
                    ) AS idade
                FROM {S}jogador
                WHERE id_jogador = %s
                """,
                (int(pid),)
            )

            if not p.empty:

                ui.profile(p.iloc[0])

            a = query(
                f"""
                SELECT
                    r.data_registro,
                    a.velocidade,
                    a.finalizacao,
                    a.passe,
                    a.drible,
                    a.defesa,
                    a.fisico
                FROM {S}avaliacao a
                JOIN {S}registro_desempenho r
                    USING(id_jogador, numero_registro)
                WHERE a.id_jogador = %s
                ORDER BY
                    r.data_registro DESC,
                    a.numero_registro DESC
                """,
                (int(pid),)
            )

            if not a.empty:

                ui.secao(
                    "Avaliação técnica",
                    "Atributos da avaliação mais recente."
                )

                skills = list(a.columns[1:])

                vals = [
                    ui.numero(a.iloc[0][k])
                    for k in skills
                ]

                labels = [
                    ui.label(k)
                    for k in skills
                ]

                fig = go.Figure(
                    go.Scatterpolar(
                        r=vals + vals[:1],
                        theta=labels + labels[:1],
                        fill="toself",
                        fillcolor="rgba(57,229,140,0.18)",
                        line=dict(
                            color="#39e58c",
                            width=3
                        ),
                        marker=dict(
                            size=7,
                            color="#39e58c"
                        ),
                        connectgaps=False,
                        name="Avaliação"
                    )
                )

                fig.update_layout(
                    template="plotly_dark",
                    height=420,
                    showlegend=False,

                    polar=dict(
                        bgcolor="#101a15",

                        radialaxis=dict(
                            range=[0, 100],
                            tickvals=[20, 40, 60, 80, 100],
                            gridcolor="#304b3c",
                            linecolor="#304b3c"
                        ),

                        angularaxis=dict(
                            gridcolor="#304b3c",
                            linecolor="#304b3c"
                        )
                    ),

                    title="Perfil técnico do atleta"
                )

                left, right = st.columns(2)

                with left:

                    st.plotly_chart(
                        ui.estilizar_grafico(fig),
                        use_container_width=True,
                        config={
                            "displaylogo": False
                        }
                    )

                with right:

                    ui.skills(
                        a.iloc[0],
                        skills
                    )

                with st.expander(
                    "Histórico de avaliações"
                ):

                    table(a)

            else:

                st.info(
                    "Este jogador ainda não possui avaliações."
                )

            ui.secao(
                "Estatísticas",
                "Registros de desempenho por temporada."
            )

            estatisticas = query(
                f"""
                SELECT
                    e.*,
                    c.nome AS clube
                FROM {S}estatistica e
                JOIN {S}clube c
                    USING(id_clube)
                WHERE e.id_jogador = %s
                """,
                (int(pid),)
            )

            table(estatisticas)


    # ======================================
    # CLUBES
    # ======================================

    elif page == "Clubes":

        df = query(
            f"""
            SELECT
                c.*,
                count(t.id_transferencia) AS contratacoes,
                coalesce(
                    sum(t.valor_transferencia),
                    0
                ) AS investimento
            FROM {S}clube c
            LEFT JOIN {S}transferencia t
                ON c.id_clube = t.id_clube_destino
            GROUP BY c.id_clube
            ORDER BY investimento DESC
            """
        )

        ui.secao(
            "Clubes cadastrados",
            "Investimentos e movimentações registradas."
        )

        ui.clubs(df)


    # ======================================
    # ESTATÍSTICAS
    # ======================================

    elif page == "Estatísticas":

        metric = st.selectbox(
            "Indicador de desempenho",
            [
                "total_gols",
                "total_assistencias",
                "nota_media",
                "valor_mercado",
                "velocidade",
                "finalizacao",
                "passe",
                "drible",
                "defesa",
                "fisico"
            ],
            format_func=ui.label
        )

        df = query(
            f"""
            SELECT
                v.*,
                a.velocidade,
                a.finalizacao,
                a.passe,
                a.drible,
                a.defesa,
                a.fisico
            FROM {S}vw_ficha_jogador v

            LEFT JOIN (
                SELECT
                    id_jogador,
                    avg(velocidade) AS velocidade,
                    avg(finalizacao) AS finalizacao,
                    avg(passe) AS passe,
                    avg(drible) AS drible,
                    avg(defesa) AS defesa,
                    avg(fisico) AS fisico
                FROM {S}avaliacao
                GROUP BY id_jogador
            ) a USING(id_jogador)
            """
        )

        df = df[
            ["jogador", metric]
        ].sort_values(
            metric,
            ascending=False
        )

        ui.secao(
            f"Ranking de {ui.label(metric).lower()}",
            "Classificação dos jogadores por indicador."
        )

        grafico_ranking(
            df,
            metric,
            ui.label(metric)
        )

        ui.secao(
            "Classificação geral",
            "Posição dos jogadores no ranking selecionado."
        )

        ui.ranking(df, metric)


    # ======================================
    # CONTRATOS
    # ======================================

    elif page == "Contratos":

        df = query(
            f"""
            SELECT
                {name} AS jogador,
                c.nome AS clube,
                ct.*
            FROM {S}contrato ct
            JOIN {S}jogador j
                USING(id_jogador)
            JOIN {S}clube c
                USING(id_clube)
            ORDER BY ct.data_inicio DESC
            """
        )

        ui.secao(
            "Vínculos contratuais",
            "Contratos registrados no banco de dados."
        )

        ui.contracts(df)


    # ======================================
    # TRANSFERÊNCIAS
    # ======================================

    elif page == "Transferências":

        df = query(
            f"""
            SELECT
                {name} AS jogador,
                o.nome AS origem,
                d.nome AS destino,
                t.valor_transferencia,
                t.data_transferencia
            FROM {S}transferencia t

            JOIN {S}jogador j
                USING(id_jogador)

            JOIN {S}clube o
                ON o.id_clube = t.id_clube_origem

            JOIN {S}clube d
                ON d.id_clube = t.id_clube_destino

            ORDER BY t.data_transferencia DESC
            """
        )

        ui.secao(
            "Movimentações do mercado",
            "Histórico de transferências registradas."
        )

        ui.transfers(df)


    # ======================================
    # CONQUISTAS
    # ======================================

    elif page == "Conquistas":

        jogadores = query(f"""
            SELECT
                j.id_jogador,
                {name} AS jogador
            FROM {S}jogador j
            ORDER BY jogador
        """)

        if jogadores.empty:
            st.info("Nenhum jogador cadastrado.")

        else:

            nomes = dict(zip(
                jogadores["id_jogador"],
                jogadores["jogador"]
            ))

            jogador_id = st.selectbox(
                "Selecione o jogador",
                options=list(nomes.keys()),
                format_func=lambda x: nomes[x],
                key="filtro_conquistas"
            )

            titulos = query(f"""
                SELECT
                    t.nome_titulo AS conquista,
                    COUNT(*) AS quantidade,
                    STRING_AGG(
                        EXTRACT(YEAR FROM t.data_titulo)::INT::TEXT,
                        ', ' ORDER BY t.data_titulo
                    ) AS anos
                FROM {S}jogador_conquista jc
                JOIN {S}titulo_coletivo t
                    USING (id_conquista)
                WHERE jc.id_jogador = %s
                GROUP BY t.nome_titulo
                ORDER BY quantidade DESC, conquista
            """, (int(jogador_id),))

            premios = query(f"""
                SELECT
                    p.nome_premio AS conquista,
                    COUNT(*) AS quantidade,
                    STRING_AGG(
                        EXTRACT(YEAR FROM p.data_premio)::INT::TEXT,
                        ', ' ORDER BY p.data_premio
                    ) AS anos
                FROM {S}jogador_conquista jc
                JOIN {S}premiacao_individual p
                    USING (id_conquista)
                WHERE jc.id_jogador = %s
                GROUP BY p.nome_premio
                ORDER BY quantidade DESC, conquista
            """, (int(jogador_id),))

            total_titulos = int(titulos["quantidade"].sum())
            total_premios = int(premios["quantidade"].sum())

            c1, c2, c3 = st.columns(3)

            c1.metric("Títulos coletivos", total_titulos)
            c2.metric("Prêmios individuais", total_premios)
            c3.metric(
                "Total de conquistas",
                total_titulos + total_premios
            )

            st.divider()

            esquerda, direita = st.columns(2)

            with esquerda:
                ui.secao("Títulos coletivos")
                conquistas_compactas(titulos)

            with direita:
                ui.secao("Premiações individuais")
                conquistas_compactas(
                    premios,
                    individual=True
                )


    # ======================================
    # TABELAS DO BANCO
    # ======================================

    elif page == "Tabelas":

        t = st.selectbox(
            "Selecionar tabela ou visão",
            [
                "jogador",
                "jogador_posicao",
                "clube",
                "contrato",
                "transferencia",
                "registro_desempenho",
                "avaliacao",
                "estatistica",
                "conquista",
                "premiacao_individual",
                "titulo_coletivo",
                "jogador_conquista",
                "vw_ficha_jogador"
            ],
            format_func=ui.label
        )

        df = query(
            f"SELECT * FROM {S}{t}"
        )

        ui.secao(
            ui.label(t),
            f"{len(df)} registros encontrados."
        )

        table(df)

        st.download_button(
            "⬇ Exportar CSV",
            df.to_csv(
                index=False
            ).encode("utf-8-sig"),
            t + ".csv",
            "text/csv",
            type="primary"
        )


    # ======================================
    # CONSULTAS DA ETAPA 6
    # ======================================

    elif page == "Consultas da etapa 6":

        queries = json.loads(
            Path(__file__)
            .with_name("consultas.json")
            .read_text(encoding="utf-8")
        )

        choice = st.selectbox(
            "Selecionar consulta",
            list(queries)
        )

        sql = queries[choice]

        with st.expander(
            "Visualizar código SQL"
        ):

            st.code(
                sql,
                language="sql"
            )

        df = query(sql)

        ui.secao(
            "Resultado da consulta",
            f"{len(df)} registros retornados."
        )

        table(df)

        st.download_button(
            "⬇ Exportar CSV",
            df.to_csv(
                index=False
            ).encode("utf-8-sig"),
            "consulta.csv",
            "text/csv",
            type="primary"
        )


    # ======================================
    # GERENCIAMENTO DE REGISTROS
    # ======================================

    elif page == "Gerenciar registros" and admin:

        ui.secao(
            "Operações no banco de dados",
            "Gerencie os registros das relações cadastradas."
        )

        manage(
            connect,
            query
        )


    # ======================================
    # ADMINISTRAÇÃO
    # ======================================

    elif page == "Administração" and admin:

        players = query(
            f"""
            SELECT
                id_jogador,
                jogador
            FROM {S}vw_ficha_jogador
            """
        )

        names = dict(
            zip(
                players.id_jogador,
                players.jogador
            )
        )

        clubs = query(
            f"""
            SELECT
                id_clube,
                nome
            FROM {S}clube
            """
        )

        cn = dict(
            zip(
                clubs.id_clube,
                clubs.nome
            )
        )

        if not names:

            st.warning(
                "Cadastre pelo menos um jogador "
                "antes de utilizar a administração."
            )

        else:

            # ==============================
            # STORED PROCEDURE
            # ==============================

            ui.secao(
                "Atualizar valor de mercado",
                "Operação realizada por meio da "
                "Stored Procedure da etapa 7."
            )

            with st.form("market"):

                p = st.selectbox(
                    "Jogador",
                    list(names),
                    format_func=names.get
                )

                value = st.number_input(
                    "Novo valor de mercado",
                    min_value=0.0,
                    step=100000.0
                )

                atualizar = st.form_submit_button(
                    "Atualizar valor",
                    type="primary",
                    use_container_width=True
                )

                if atualizar:

                    execute(
                        f"""
                        CALL {S}atualizar_valor_mercado(
                            %s,
                            %s
                        )
                        """,
                        (
                            int(p),
                            value
                        )
                    )

                    st.success(
                        "Valor de mercado atualizado."
                    )


            # ==============================
            # CADASTRAR TRANSFERÊNCIA
            # ==============================

            ui.secao(
                "Cadastrar transferência",
                "Operação validada pelo Trigger da etapa 7."
            )

            if len(cn) < 2:

                st.warning(
                    "São necessários pelo menos dois "
                    "clubes cadastrados."
                )

            else:

                with st.form("transfer"):

                    tid = st.number_input(
                        "ID da transferência",
                        min_value=1,
                        step=1,

                        value=int(
                            query(
                                f"""
                                SELECT
                                    coalesce(
                                        max(id_transferencia),
                                        0
                                    ) + 1
                                FROM {S}transferencia
                                """
                            ).iloc[0, 0]
                        )
                    )

                    p = st.selectbox(
                        "Jogador",
                        list(names),
                        format_func=names.get
                    )

                    esquerda, direita = st.columns(2)

                    with esquerda:

                        o = st.selectbox(
                            "Clube de origem",
                            list(cn),
                            format_func=cn.get
                        )

                    with direita:

                        d = st.selectbox(
                            "Clube de destino",
                            list(cn),
                            format_func=cn.get
                        )

                    date = st.date_input(
                        "Data da transferência",

                        min_value=pd.Timestamp(
                            "1900-01-01"
                        ).date(),

                        max_value=pd.Timestamp(
                            "2100-01-01"
                        ).date()
                    )

                    value = st.number_input(
                        "Valor da transferência",
                        min_value=0.0,
                        step=100000.0
                    )

                    cadastrar = st.form_submit_button(
                        "Cadastrar transferência",
                        type="primary",
                        use_container_width=True
                    )

                    if cadastrar:

                        if o == d:

                            st.warning(
                                "Os clubes de origem e destino "
                                "devem ser diferentes."
                            )

                        else:

                            execute(
                                f"""
                                INSERT INTO {S}transferencia(
                                    id_transferencia,
                                    id_jogador,
                                    id_clube_origem,
                                    id_clube_destino,
                                    data_transferencia,
                                    valor_transferencia
                                )
                                VALUES (
                                    %s,
                                    %s,
                                    %s,
                                    %s,
                                    %s,
                                    %s
                                )
                                """,
                                (
                                    int(tid),
                                    int(p),
                                    int(o),
                                    int(d),
                                    date,
                                    value
                                )
                            )

                            st.success(
                                "Transferência cadastrada."
                            )


# ==========================================
# TRATAMENTO DE ERROS
# ==========================================

except psycopg.Error as e:

    st.error(
        f"Erro no PostgreSQL: {e}"
    )

except ValueError as e:

    st.error(
        f"Erro ao processar os dados: {e}"
    )


# ==========================================
# RODAPÉ
# ==========================================

ui.rodape()

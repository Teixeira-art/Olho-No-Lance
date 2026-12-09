
from pathlib import Path
from html import escape
import math

import streamlit as st
import pandas as pd


# ==========================================
# OLHO NO LANCE 4.0
# ==========================================

CSS = (
    "<style>"
    + Path(__file__).with_name("style.css").read_text(
        encoding="utf-8"
    )
    + """
    .onl-grid {
        display: grid;
        grid-template-columns: repeat(auto-fill, minmax(235px, 1fr));
        gap: 16px;
        margin: 16px 0;
    }

    .onl-card {
        background: linear-gradient(145deg, #192b21, #111a16);
        border: 1px solid #263a30;
        border-radius: 16px;
        padding: 22px;
        transition: transform .2s, border-color .2s;
    }

    .onl-card:hover {
        transform: translateY(-3px);
        border-color: #39e58c;
    }

    .onl-card h3 {
        margin: 10px 0 !important;
        font-size: 19px !important;
    }

    .onl-muted {
        color: #91a59b;
        font-size: 13px;
        margin: 5px 0;
    }

    .onl-value {
        color: #39e58c;
        font-size: 25px;
        font-weight: 800;
        margin: 12px 0 2px;
    }

    .onl-tag {
        display: inline-block;
        background: #203b2c;
        color: #83e6ad;
        border-radius: 6px;
        padding: 5px 9px;
        font-size: 11px;
        margin: 4px 3px 4px 0;
    }

    .onl-rank {
        background: #141e1b;
        border: 1px solid #263a30;
        border-radius: 12px;
        padding: 16px;
        margin: 8px 0;
        display: flex;
        align-items: center;
        gap: 16px;
    }

    .onl-rank-number {
        color: #91a59b;
        font-weight: 800;
        font-size: 20px;
        min-width: 32px;
    }

    .onl-rank-body {
        flex: 1;
        min-width: 0;
    }

    .onl-rank-value {
        color: #39e58c;
        font-weight: 750;
        font-size: 18px;
    }

    .onl-stat-grid {
        display: grid;
        grid-template-columns: repeat(3, 1fr);
        gap: 8px;
        margin-top: 16px;
    }

    .onl-stat {
        background: #0f1914;
        border-radius: 8px;
        padding: 10px 5px;
        text-align: center;
    }

    .onl-stat strong {
        display: block;
        color: #f1f5f3;
        font-size: 19px;
    }

    .onl-stat small {
        color: #91a59b;
        font-size: 10px;
        text-transform: uppercase;
    }

    .onl-transfer {
        background: #141e1b;
        border: 1px solid #263a30;
        border-radius: 14px;
        padding: 20px;
        margin-bottom: 12px;
    }

    .onl-transfer-flow {
        display: flex;
        align-items: center;
        justify-content: space-between;
        gap: 15px;
        margin: 18px 0;
    }

    .onl-transfer-club {
        flex: 1;
        text-align: center;
        background: #20332b;
        border-radius: 10px;
        padding: 15px;
        font-weight: 650;
    }

    .onl-arrow {
        color: #39e58c;
        font-size: 25px;
    }

    @media (max-width: 600px) {
        .onl-grid {
            grid-template-columns: 1fr;
        }
        .onl-rank {
            flex-wrap: wrap;
        }
        .onl-transfer-flow {
            flex-direction: column;
        }
    }
    </style>
    """
)


def aplicar_estilo():
    st.markdown(CSS, unsafe_allow_html=True)


# ==========================================
# FUNÇÕES AUXILIARES
# ==========================================

LABELS = {
    "id_jogador": "ID do jogador",
    "id_clube": "ID do clube",
    "id_contrato": "ID do contrato",
    "id_transferencia": "ID da transferência",
    "primeiro_nome": "Primeiro nome",
    "nome_do_meio": "Nome do meio",
    "ultimo_nome": "Sobrenome",
    "data_nascimento": "Nascimento",
    "valor_mercado": "Valor de mercado",
    "valor_transferencia": "Valor da transferência",
    "valor_contratual": "Valor contratual",
    "total_jogos": "Jogos",
    "total_gols": "Gols",
    "total_assistencias": "Assistências",
    "nota_media": "Nota média",
    "velocidade": "Velocidade",
    "finalizacao": "Finalização",
    "passe": "Passe",
    "drible": "Drible",
    "defesa": "Defesa",
    "fisico": "Físico",
    "posicoes": "Posições",
    "clubes_vigentes": "Clubes vigentes",
    "nacionalidade": "Nacionalidade",
    "data_fundacao": "Fundação",
    "data_inicio": "Início",
    "data_termino": "Término",
    "data_transferencia": "Data da transferência",
    "tipo_vinculo": "Tipo de vínculo",
    "contratacoes": "Contratações",
    "investimento": "Investimento",
    "numero_registro": "Número do registro",
    "data_registro": "Data do registro",
    "minutos_jogados": "Minutos jogados",
    "cartoes_amarelos": "Cartões amarelos",
    "cartoes_vermelhos": "Cartões vermelhos",
    "papel_na_conquista": "Papel na conquista",
}


def label(nome):
    return LABELS.get(
        str(nome),
        str(nome).replace("_", " ").capitalize()
    )


def ausente(valor):
    if valor is None:
        return True

    try:
        return bool(pd.isna(valor))
    except (TypeError, ValueError):
        return False


def texto(valor, padrao="Não informado"):
    if ausente(valor):
        return padrao

    valor = str(valor).strip()

    return valor if valor else padrao


def safe(valor):
    return escape(texto(valor))


def numero(valor, padrao=None):
    try:
        n = float(valor)

        if math.isfinite(n):
            return n

    except (TypeError, ValueError, OverflowError):
        pass

    return padrao


def formatar_numero(valor):
    n = numero(valor)

    if n is None:
        return "—"

    if n.is_integer():
        return f"{n:,.0f}".replace(",", ".")

    return f"{n:.1f}".replace(".", ",")


def formatar_valor(valor):
    n = numero(valor)

    if n is None:
        return "Não informado"

    if n >= 1_000_000_000:
        return f"{n / 1_000_000_000:.2f} bi".replace(".", ",")

    if n >= 1_000_000:
        return f"{n / 1_000_000:.1f} mi".replace(".", ",")

    if n >= 1_000:
        return f"{n / 1_000:.1f} mil".replace(".", ",")

    return formatar_numero(n)


def formatar_data(valor):
    if ausente(valor):
        return "Não informado"

    try:
        return pd.Timestamp(valor).strftime("%d/%m/%Y")
    except (ValueError, TypeError):
        return texto(valor)


def iniciais(nome):
    partes = texto(nome).split()

    return "".join(
        palavra[0] for palavra in partes[:2]
    ).upper()


def render(html):
    st.markdown(html, unsafe_allow_html=True)


def vazio(df):
    if df.empty:
        st.info("Nenhum registro encontrado.")
        return True

    return False


# ==========================================
# CABEÇALHOS
# ==========================================

def hero(titulo, subtitulo, categoria="OLHO NO LANCE"):

    render(
        f'<div class="onl-hero">'
        f'<div class="onl-eyebrow">{safe(categoria)}</div>'
        f'<div class="onl-title">{safe(titulo)}</div>'
        f'<div class="onl-subtitle">{safe(subtitulo)}</div>'
        f'</div>'
    )


def secao(titulo, descricao=""):

    render(
        f'<div class="onl-section">'
        f'<div class="onl-section-title">{safe(titulo)}</div>'
        f'<div class="onl-section-description">'
        f'{escape(str(descricao))}</div>'
        f'</div>'
    )


# ==========================================
# RANKINGS
# ==========================================

def ranking(df, metric):

    if vazio(df):
        return

    valores = [
        numero(v, 0)
        for v in df[metric]
    ]

    maximo = max(valores, default=0)

    for i, (_, row) in enumerate(df.iterrows(), 1):

        valor = numero(row.get(metric))

        porcentagem = (
            max(0, min(100, valor / maximo * 100))
            if maximo > 0 and valor is not None
            else 0
        )

        if metric.startswith("valor_"):
            exibicao = formatar_valor(valor)
        else:
            exibicao = formatar_numero(valor)

        nome = texto(row.get("jogador"))

        render(
            f'<div class="onl-rank">'
            f'<div class="onl-rank-number">{i:02d}</div>'
            f'<div class="onl-avatar" style="margin:0">'
            f'{safe(iniciais(nome))}</div>'
            f'<div class="onl-rank-body">'
            f'<strong>{safe(nome)}</strong>'
            f'<div class="onl-muted">{safe(label(metric))}</div>'
            f'<div class="onl-skill-track">'
            f'<div class="onl-skill-fill" style="'
            f'width:{porcentagem}%;background:#39e58c">'
            f'</div></div></div>'
            f'<div class="onl-rank-value">{safe(exibicao)}</div>'
            f'</div>'
        )


# ==========================================
# CARTÕES DE JOGADORES
# ==========================================

def player_html(row):

    nome = texto(row.get("jogador"))
    nacionalidade = texto(row.get("nacionalidade"))
    posicao = texto(row.get("posicoes"))
    clube = texto(row.get("clubes_vigentes"), "Sem vínculo informado")

    return (
        f'<div class="onl-card">'
        f'<div class="onl-avatar">{safe(iniciais(nome))}</div>'
        f'<h3>{safe(nome)}</h3>'
        f'<div class="onl-muted">{safe(nacionalidade)}</div>'
        f'<span class="onl-tag">{safe(posicao)}</span>'
        f'<div class="onl-muted">{safe(clube)}</div>'
        f'<div class="onl-value">'
        f'{safe(formatar_valor(row.get("valor_mercado")))}</div>'
        f'<div class="onl-player-label">Valor de mercado</div>'
        f'<div class="onl-stat-grid">'
        f'<div class="onl-stat">'
        f'<strong>{formatar_numero(row.get("total_jogos"))}</strong>'
        f'<small>Jogos</small></div>'
        f'<div class="onl-stat">'
        f'<strong>{formatar_numero(row.get("total_gols"))}</strong>'
        f'<small>Gols</small></div>'
        f'<div class="onl-stat">'
        f'<strong>{formatar_numero(row.get("total_assistencias"))}</strong>'
        f'<small>Assist.</small></div>'
        f'</div></div>'
    )


def players(df):

    if vazio(df):
        return

    st.caption(f"{len(df)} jogadores encontrados")

    cards = "".join(
        player_html(row)
        for _, row in df.iterrows()
    )

    render(f'<div class="onl-grid">{cards}</div>')


def cartao_jogador(nome, nacionalidade, posicao, valor_mercado):

    render(
        player_html({
            "jogador": nome,
            "nacionalidade": nacionalidade,
            "posicoes": posicao,
            "valor_mercado": valor_mercado
        })
    )


# ==========================================
# FICHA INDIVIDUAL
# ==========================================

def profile(row):

    nome = " ".join(
        texto(row.get(campo), "")
        for campo in [
            "primeiro_nome",
            "nome_do_meio",
            "ultimo_nome"
        ]
    ).strip()

    render(
        f'<div class="onl-hero">'
        f'<div class="onl-eyebrow">Ficha do atleta</div>'
        f'<div class="onl-title">{safe(nome)}</div>'
        f'<div class="onl-subtitle">'
        f'{safe(row.get("nacionalidade"))} · '
        f'Nascimento: {safe(formatar_data(row.get("data_nascimento")))}'
        f'</div></div>'
    )

    idade = formatar_numero(row.get("idade"))
    altura = numero(row.get("altura"))
    peso = numero(row.get("peso"))

    cols = st.columns(4)

    cols[0].metric("Idade", idade + " anos" if idade != "—" else idade)

    cols[1].metric(
        "Altura",
        f"{altura:.2f} m" if altura is not None else "—"
    )

    cols[2].metric(
        "Peso",
        f"{peso:.1f} kg" if peso is not None else "—"
    )

    cols[3].metric(
        "Valor de mercado",
        formatar_valor(row.get("valor_mercado"))
    )


# ==========================================
# AVALIAÇÕES TÉCNICAS
# ==========================================

def barra_habilidade(nome, valor):

    valor = numero(valor)

    if valor is None:
        st.caption(f"{label(nome)}: não informado")
        return

    valor = max(0, min(100, valor))

    if valor >= 85:
        cor = "#39e58c"
    elif valor >= 70:
        cor = "#84cc16"
    elif valor >= 55:
        cor = "#eab308"
    elif valor >= 40:
        cor = "#f97316"
    else:
        cor = "#ef4444"

    render(
        f'<div class="onl-skill">'
        f'<div class="onl-skill-header">'
        f'<span>{safe(label(nome))}</span>'
        f'<strong style="color:{cor}">{valor:.0f}</strong>'
        f'</div>'
        f'<div class="onl-skill-track">'
        f'<div class="onl-skill-fill" style="'
        f'width:{valor}%;background:{cor}"></div>'
        f'</div></div>'
    )


def skills(row, campos):

    secao("Atributos técnicos")

    for campo in campos:
        barra_habilidade(campo, row.get(campo))


# ==========================================
# CLUBES
# ==========================================

def clubs(df):

    if vazio(df):
        return

    cards = []

    for _, row in df.iterrows():

        nome = texto(row.get("nome"))

        cards.append(
            f'<div class="onl-card">'
            f'<div class="onl-avatar">{safe(iniciais(nome))}</div>'
            f'<h3>{safe(nome)}</h3>'
            f'<span class="onl-tag">{safe(row.get("pais"))}</span>'
            f'<div class="onl-muted">'
            f'Fundação: {safe(formatar_data(row.get("data_fundacao")))}'
            f'</div>'
            f'<div class="onl-value">'
            f'{safe(formatar_valor(row.get("investimento")))}</div>'
            f'<div class="onl-player-label">Investimento registrado</div>'
            f'<div class="onl-muted">'
            f'{formatar_numero(row.get("contratacoes"))} contratações'
            f'</div></div>'
        )

    render(
        '<div class="onl-grid">'
        + "".join(cards)
        + '</div>'
    )


# ==========================================
# CONTRATOS
# ==========================================

def contracts(df):

    if vazio(df):
        return

    cards = []

    for _, row in df.iterrows():

        inicio = formatar_data(row.get("data_inicio"))
        termino = formatar_data(row.get("data_termino"))

        cards.append(
            f'<div class="onl-card">'
            f'<span class="onl-tag">{safe(row.get("tipo_vinculo"))}</span>'
            f'<h3>{safe(row.get("jogador"))}</h3>'
            f'<div class="onl-muted">{safe(row.get("clube"))}</div>'
            f'<div class="onl-value">'
            f'{safe(formatar_valor(row.get("valor_contratual")))}</div>'
            f'<div class="onl-player-label">Valor contratual</div>'
            f'<div class="onl-muted">Início: {safe(inicio)}</div>'
            f'<div class="onl-muted">Término: {safe(termino)}</div>'
            f'</div>'
        )

    render(
        '<div class="onl-grid">'
        + "".join(cards)
        + '</div>'
    )


# ==========================================
# TRANSFERÊNCIAS
# ==========================================

def transfers(df):

    if vazio(df):
        return

    for _, row in df.iterrows():

        render(
            f'<div class="onl-transfer">'
            f'<div class="onl-eyebrow">Transferência</div>'
            f'<h3>{safe(row.get("jogador"))}</h3>'
            f'<div class="onl-transfer-flow">'
            f'<div class="onl-transfer-club">'
            f'{safe(row.get("origem"))}</div>'
            f'<div class="onl-arrow">→</div>'
            f'<div class="onl-transfer-club">'
            f'{safe(row.get("destino"))}</div>'
            f'</div>'
            f'<div class="onl-value">'
            f'{safe(formatar_valor(row.get("valor_transferencia")))}</div>'
            f'<div class="onl-muted">'
            f'{safe(formatar_data(row.get("data_transferencia")))}'
            f'</div></div>'
        )


# ==========================================
# CONQUISTAS
# ==========================================

def awards(df, team=False):

    if vazio(df):
        return

    cards = []

    campo_nome = "nome_titulo" if team else "nome_premio"
    campo_data = "data_titulo" if team else "data_premio"

    categoria = "Título coletivo" if team else "Premiação individual"

    for _, row in df.iterrows():

        clube = (
            f'<div class="onl-muted">{safe(row.get("clube"))}</div>'
            if team else ""
        )

        cards.append(
            f'<div class="onl-card">'
            f'<div style="font-size:32px">🏆</div>'
            f'<span class="onl-tag">{categoria}</span>'
            f'<h3>{safe(row.get(campo_nome))}</h3>'
            f'<strong>{safe(row.get("jogador"))}</strong>'
            f'{clube}'
            f'<div class="onl-muted">'
            f'{safe(formatar_data(row.get(campo_data)))}</div>'
            f'<div class="onl-muted">'
            f'{safe(row.get("papel_na_conquista"))}</div>'
            f'</div>'
        )

    render(
        '<div class="onl-grid">'
        + "".join(cards)
        + '</div>'
    )


# ==========================================
# GRÁFICOS
# ==========================================

def estilizar_grafico(fig):

    fig.update_layout(
        paper_bgcolor="rgba(0,0,0,0)",
        plot_bgcolor="rgba(0,0,0,0)",

        font=dict(
            family="Inter, Segoe UI, sans-serif",
            color="#f1f5f3",
            size=12
        ),

        colorway=[
            "#39e58c",
            "#16a34a",
            "#38bdf8",
            "#eab308",
            "#a78bfa"
        ],

        margin=dict(
            l=20,
            r=20,
            t=55,
            b=25
        ),

        hoverlabel=dict(
            bgcolor="#192820",
            font_color="#f1f5f3",
            bordercolor="#39e58c"
        ),

        legend=dict(
            bgcolor="rgba(0,0,0,0)"
        )
    )

    fig.update_xaxes(
        gridcolor="#263a30",
        zerolinecolor="#263a30"
    )

    fig.update_yaxes(
        gridcolor="#263a30",
        zerolinecolor="#263a30"
    )

    return fig


def rodape():

    render(
        '<div class="onl-footer">'
        'OLHO NO LANCE · 2026'
        '<br>Futebol, dados e inteligência.'
        '</div>'
    )

def conquistas_compactas(df, individual=False):

    if df.empty:
        st.info("Nenhuma conquista cadastrada.")
        return

    icone = "🏅" if individual else "🏆"
    cor = "#E5BC64" if individual else "#39E58C"

    html = '<div class="onl-achievements">'

    for _, row in df.iterrows():

        nome = escape(str(row["conquista"]))
        anos = escape(str(row["anos"]))
        quantidade = int(row["quantidade"])

        html += f"""
        <div class="onl-achievement-row">
            <div class="onl-achievement-icon">
                {icone}
            </div>
            <div class="onl-achievement-info">
                <div class="onl-achievement-name">
                    {nome}
                </div>
                <div class="onl-achievement-years">
                    {anos}
                </div>
            </div>
            <div class="onl-achievement-count"
                 style="color:{cor}">
                {quantidade}×
            </div>
        </div>
        """

    html += "</div>"

    st.markdown(html, unsafe_allow_html=True)
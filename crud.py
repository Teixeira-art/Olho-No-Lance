import streamlit as st
from visual import label as friendly_label
from psycopg import sql
from datetime import date
from decimal import Decimal

S='olho_no_lance'
# Campos definidos exclusivamente pelo código; valores sempre parametrizados.
F={
'jogador': 'id_jogador:i primeiro_nome:t nome_do_meio:o ultimo_nome:t data_nascimento:d nacionalidade:t altura:n peso:n valor_mercado:m',
'clube':'id_clube:i nome:t pais:t data_fundacao:b',
'jogador_posicao':'id_jogador:j posicao:t',
'contrato':'id_contrato:i tipo_vinculo:t data_inicio:d data_termino:b valor_contratual:m id_jogador:j id_clube:c',
 'transferencia':'id_transferencia:i valor_transferencia:m data_transferencia:d id_jogador:j id_clube_origem:c id_clube_destino:c',
'avaliacao':'id_jogador:j numero_registro:i data_registro:d velocidade:h finalizacao:h passe:h drible:h defesa:h fisico:h',
'estatistica':'id_jogador:j numero_registro:i data_registro:d temporada:t jogos_disputados:z minutos_jogados:z gols:z assistencias:z cartoes_amarelos:z cartoes_vermelhos:z id_clube:c',
'premiacao_individual':'id_conquista:i descricao_conquista:t nome_premio:t data_premio:d',
 'titulo_coletivo':'id_conquista:i descricao_conquista:t nome_titulo:t data_titulo:d id_clube:c',
'jogador_conquista':'id_jogador:j id_conquista:k papel_na_conquista:t'}
PK={t:([ 'id_jogador','numero_registro'] if t in ('avaliacao','estatistica') else ['id_jogador','posicao'] if t=='jogador_posicao' else ['id_jogador','id_conquista'] if t=='jogador_conquista' else [v.split(':')[0]]) for t,v in F.items()}
def relation(t): return sql.Identifier(S,t)
def insert(cur,t,values):
    cur.execute(sql.SQL('INSERT INTO {} ({}) VALUES ({})').format(relation(t),sql.SQL(',').join(map(sql.Identifier,values)),sql.SQL(',').join([sql.Placeholder() for _ in values])),list(values.values()))
def delete(cur,t,keys):
    cur.execute(sql.SQL('DELETE FROM {} WHERE {}').format(relation(t),sql.SQL(' AND ').join(sql.SQL('{} = %s').format(sql.Identifier(k)) for k in keys)),list(keys.values()))
    return cur.rowcount

def manage(connect,query):
    st.header('Gerenciamento de registros')
    st.caption('Operações reais no PostgreSQL. Exclusões respeitam as chaves estrangeiras; não há exclusão em cascata automática.')
    t=st.selectbox('O que deseja gerenciar?',list(F),format_func=friendly_label); op=st.radio('Operação',['Inserir','Remover','Editar'],horizontal=True)
    fields=dict(x.split(':') for x in F[t].split()); keys=PK[t]
    df=query(f'SELECT * FROM {S}.{t}')
    with st.expander("Ver registros existentes"):
        st.dataframe(df.rename(columns=friendly_label),hide_index=True)
    old={}
    if op!='Inserir':
        if df.empty: st.info('Nenhum registro.'); return
        rows=df[keys].to_dict('records'); idx=st.selectbox('Registro',range(len(rows)),format_func=lambda i:' · '.join(str(df.iloc[i][k]) for k in ('primeiro_nome','ultimo_nome','nome','nome_premio','nome_titulo','posicao') if k in df.columns) or ' / '.join(str(v) for v in rows[i].values())); old={k:(v.item() if hasattr(v,'item') else v) for k,v in rows[idx].items()}
        if op=='Remover':
            if st.checkbox('Confirmo a exclusão permanente',key=f'confirm_{t}_{idx}') and st.button('Remover registro',key=f'del_{t}_{idx}'):
                with connect() as conn,conn.cursor() as cur:
                    if not delete(cur,t,old): raise ValueError('Registro não encontrado.')
                    if t in ('avaliacao','estatistica'): delete(cur,'registro_desempenho',old)
                    if t in ('premiacao_individual','titulo_coletivo'): delete(cur,'conquista',old)
                st.success('Registro removido. Atualize a página para conferir.')
            return
        if t in ('jogador_posicao','avaliacao','estatistica','premiacao_individual','titulo_coletivo'):
            st.info('Edição de especializações não disponível; use inserção e remoção.'); return
    refs={}
    for code,tab,key,label in [('j','vw_ficha_jogador','id_jogador','jogador'),('c','clube','id_clube','nome'),('k','conquista','id_conquista','descricao_conquista')]:
        if code in fields.values():
            r=query(f'SELECT {key},{label} FROM {S}.{tab} ORDER BY {key}'); refs[code]={int(i):str(n) for i,n in zip(r[key],r[label])}
            if not refs[code]: st.warning('Cadastre primeiro os registros relacionados.'); return
    vals={}; record=df.iloc[idx] if op=='Editar' else None
    with st.form(f'form_{t}_{op}_{old}'):
        for k,kind in fields.items():
            if op=='Editar' and k in keys: continue
            default=record[k] if record is not None else None
            if default is not None and str(default) in ('NaT','nan','<NA>'): default=None
            label=friendly_label(k)
            if kind in refs:
                options=list(refs[kind]); v=st.selectbox(label,options,index=options.index(int(default)) if default is not None else 0,format_func=lambda x,r=refs[kind]:f'{x} — {r[x]}')
            elif kind in ('d','b'):
                v=st.date_input(label,value=default if default is not None and str(default) not in ('NaT','nan') else (None if kind=='b' else date.today()),min_value=date(1800,1,1),max_value=date(2100,12,31))
            elif kind in ('i','z'):
                v=st.number_input(label,min_value=0 if kind=='z' else 1,value=int(default) if default is not None else (0 if kind=='z' else 1),step=1)
            elif kind in ('h','m','n'):
                v=st.number_input(label,min_value=0.0,max_value=100.0 if kind=='h' else None,value=float(default) if default is not None and str(default)!='nan' else (50.0 if kind=='h' else 0.0),step=0.01); v=None if kind=='n' and v==0 else Decimal(str(v))
            else: v=st.text_input(label,value=str(default) if default is not None else '').strip(); v=v or None
            vals[k]=v
        submitted=st.form_submit_button('Salvar')
    if not submitted: return
    with connect() as conn,conn.cursor() as cur:
        if op=='Editar':
            if t=='jogador':
                market=vals.pop('valor_mercado'); cur.execute('CALL olho_no_lance.atualizar_valor_mercado(%s,%s)',(old['id_jogador'],market))
            if vals:
                cur.execute(sql.SQL('UPDATE {} SET {} WHERE {}').format(relation(t),sql.SQL(',').join(sql.SQL('{} = %s').format(sql.Identifier(k)) for k in vals),sql.SQL(' AND ').join(sql.SQL('{} = %s').format(sql.Identifier(k)) for k in old)),list(vals.values())+list(old.values()))
        else:
            if t in ('avaliacao','estatistica'):
                parent={k:vals[k] for k in keys}; parent['data_registro']=vals.pop('data_registro'); insert(cur,'registro_desempenho',parent)
            if t in ('premiacao_individual','titulo_coletivo'):
                insert(cur,'conquista',{'id_conquista':vals['id_conquista'],'descricao_conquista':vals.pop('descricao_conquista')})
            insert(cur,t,vals)
    st.success('Operação concluída. Atualize a página para conferir.')

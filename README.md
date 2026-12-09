# Olho no Lance 3.0 — Etapa 8
Use o banco existente das etapas 5–7. Não execute novamente a etapa 5: ela recria tabelas.

## Windows / PowerShell
Abra esta pasta no VS Code. Execute:

```powershell
py -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
.\.venv\Scripts\python.exe -m streamlit run app.py --server.address 127.0.0.1
```
Acesse http://127.0.0.1:8501. Use o nome real do banco e as credenciais da etapa 7. Se a versão anterior já funciona, pode usar o Python do ambiente virtual anterior para executar este app.py. Se houver bloqueio de DLL pelo Windows, consulte a política de segurança; não desative proteções para instalar o app.

## Demonstração
1. Entre como leitor: abra Consultas da etapa 6, confira SQL e exporte CSV. O menu de gerenciamento não aparece.
2. Entre como administrador: em Gerenciar registros, insira um jogador com ID livre, posição, clube ou contrato. Altura/peso zero significam ausência de informação. IDs são manuais.
3. Insira uma avaliação ou estatística: superclasse e subclasse são gravadas na mesma transação. Faça o mesmo para uma conquista e vincule ao jogador separadamente.
4. Em Administração, atualize o valor de mercado pelo procedimento. Teste uma transferência com data anterior ao nascimento para demonstrar o trigger.
5. Remova um registro de teste com confirmação. Para excluir jogador ou clube referenciado, remova primeiro os vínculos dependentes. Para excluir conquista, remova primeiro os vínculos jogador_conquista. Não há cascata automática.
6. Feche e reabra: alterações confirmadas permanecem no banco.

## Escopo
Consultas originais 1–7 (incluindo 6b), visão, dashboard, gráficos, filtros, CSV, login PostgreSQL, inserção e remoção em dez tipos de formulário. Edição de relações simples; especializações e posições têm inserção/remoção. O banco controla integridade e permissões. Nenhum DDL é executado pelo aplicativo. Teste de sintaxe realizado; teste integrado no PostgreSQL do usuário ainda necessário.

# Sistema de Suporte (SEA Tecnologia)

Aplicacao web de suporte com tres perfis de acesso:

- cliente: abre e acompanha tickets
- agente: atende tickets e atualiza status
- administrador: possui as permissoes do agente e tambem gerencia usuarios

O projeto foi construido com Ruby on Rails, PostgreSQL, Hotwire e TailwindCSS, com foco em regras de negocio, autorizacao server-side e testes automatizados.

## 1. Stack tecnica

- Ruby 3.2+
- Rails 8.0.5
- PostgreSQL
- Devise (autenticacao)
- Policies customizadas (autorizacao)
- Hotwire (Turbo)
- TailwindCSS
- Minitest

## 2. Diagrama ER (banco de dados)

```mermaid
erDiagram
  USERS ||--o{ TICKETS : "customer_id"
  USERS ||--o{ TICKETS : "agent_id"
  USERS ||--o{ COMMENTS : "author_id"
  TICKETS ||--o{ COMMENTS : "ticket_id"

  USERS {
    bigint id PK
    string name
    string email UNIQUE
    integer role
    string encrypted_password
    datetime created_at
    datetime updated_at
  }

  TICKETS {
    bigint id PK
    string title
    text description
    integer priority
    integer status
    datetime due_at
    datetime closed_at
    bigint customer_id FK
    bigint agent_id FK nullable
    datetime created_at
    datetime updated_at
  }

  COMMENTS {
    bigint id PK
    text body
    boolean internal
    bigint ticket_id FK
    bigint author_id FK
    datetime created_at
    datetime updated_at
  }
```

## 3. Perfis, permissoes e portais

Portais de login:

- cliente: `/customer/sign_in`
- agente: `/agent/sign_in`
- administrador: `/admin/sign_in`

Matriz de permissoes:

- cliente:
  - cria e acompanha apenas seus proprios tickets
  - pode comentar em seus tickets
  - nao pode ver notas internas
  - pode fechar ticket quando estiver resolvido
- agente:
  - acessa fila geral de tickets
  - assume tickets
  - altera status conforme transicoes permitidas
  - cria comentarios publicos e internos
- administrador:
  - tudo que agente faz
  - CRUD de usuarios
  - CRUD de clientes (area administrativa)

## 4. Credenciais de seed (para avaliacao)

Ao rodar `db:seed`, estas contas sao criadas automaticamente:

- administrador: `admin@local.test` / `Password123!`
- agente: `agent@local.test` / `Password123!`
- cliente: `customer@local.test` / `Password123!`

Tambem sao criados tickets e comentarios de exemplo para facilitar a demonstracao.

## 5. Como rodar localmente (Windows, sem erros)

Este repositorio inclui launcher pronto para Windows em path com acento:

- `bin/dev.cmd`
- `bin/dev.ps1`
- `bin/test.cmd`
- `bin/test.ps1`
- `Procfile.windows.dev`

### 5.1 Pre-requisitos

- Ruby 3.2 com DevKit (ex.: `C:\Ruby32-x64`)
- PostgreSQL ativo
- usuario/senha de banco configurados para desenvolvimento

Configuracao padrao usada pelo projeto:

- host: `127.0.0.1`
- porta: `5435` (launcher Windows)
- usuario: `postgres`
- senha: `postgres`

### 5.2 Setup inicial

```powershell
Set-Location "c:\Users\yagoc\OneDrive\Area de Trabalho\test-rails-SEA-tecnologia"

# Opcional: garantir Ruby 3.2 neste terminal
$env:Path = "C:\Ruby32-x64\bin;C:\Ruby32-x64\msys64\ucrt64\bin;" + $env:Path

bundle install
bundle exec rails db:create db:migrate db:seed
```

### 5.3 Subir a aplicacao

Forma recomendada no Windows:

```powershell
.\bin\dev.cmd
```

A aplicacao sobe com servidor Rails e watcher do Tailwind via Foreman.

## 6. Como rodar os testes

Forma recomendada no Windows (usa path ASCII e variaveis de banco do projeto):

```powershell
.\bin\test.cmd
```

Suite completa:

```powershell
bundle exec rails test
```

Apenas integracao:

```powershell
bundle exec rails test test/integration
```

Apenas system tests:

```powershell
bundle exec rails test test/system
```

Lint de codigo (estilo e espacamento):

```powershell
bin/lint
```

## 6.2 Checklist rapido de entrega

Antes de compartilhar com recrutador, valide:

1. setup concluido com `bundle install` e `rails db:create db:migrate db:seed`
2. app sobe com `bin/dev.cmd` sem erro de PID
3. portais de login abrem:
   - `http://127.0.0.1:5000/customer/sign_in`
   - `http://127.0.0.1:5000/agent/sign_in`
   - `http://127.0.0.1:5000/admin/sign_in`
4. testes passam com `bin/test.cmd`
5. lint passa com `bin/lint`
6. preview de emails abre em `http://127.0.0.1:5000/letter_opener`

## 6.3 Troubleshooting (Windows)

- Erro de conexao no teste (porta 5432):
  - use `bin/test.cmd` (ele configura `POSTGRES_PORT=5435`)
- Erro "A server is already running (pid ...)":
  - remova `X:\tmp\pids\server.pid` e suba novamente com `bin/dev.cmd`
- Projeto em pasta com acento/caracter especial:
  - use sempre os launchers `bin/dev.cmd` e `bin/test.cmd` (mapeiam para `X:`)

## 6.4 Visualizar emails em desenvolvimento (letter_opener_web)

O projeto usa `letter_opener_web` no ambiente de desenvolvimento para facilitar validacao funcional dos emails.

Passos:

1. iniciar a aplicacao com `bin/dev.cmd`
2. executar uma acao que dispare email (ex.: criar conta de cliente, criar/atualizar ticket)
3. abrir no navegador: `http://127.0.0.1:5000/letter_opener`

Nesta pagina voce consegue abrir cada email gerado e inspecionar assunto, remetente, destinatarios e corpo HTML/texto.

## 7. Decisoes tecnicas

- Devise para autenticacao:
  - reduz risco de implementar fluxo sensivel manualmente
  - suporte consolidado de sessao e recuperacao de senha
- Policies customizadas para autorizacao:
  - regras de permissao centralizadas
  - escopos de consulta por perfil (`policy_scope`)
- Estados e transicoes do ticket no model:
  - validacao server-side das transicoes permitidas
  - evita mudancas invalidas por manipulacao de request
- SLA calculado por prioridade:
  - `due_at` definido na criacao
  - indicador de estado (`on_time`, `warning`, `overdue`)
- Hotwire/Turbo:
  - atualizacao de comentarios e acoes sem reload completo
- TailwindCSS:
  - padronizacao visual e produtividade para interface

## 8. Seguranca aplicada

- controle de acesso no servidor (nao somente na interface)
- strong parameters nos controllers
- protecao CSRF padrao Rails
- escaping padrao em views
- separacao de dados internos/publicos em comentarios
- cabecalhos de seguranca na resposta HTTP

## 9. Estrutura principal do projeto

- `app/controllers/customer`: fluxo do cliente
- `app/controllers/agent`: fila de atendimento interno
- `app/controllers/admin`: administracao (usuarios/clientes)
- `app/policies`: autorizacao por perfil
- `app/models`: regras de dominio
- `db/seeds.rb`: contas e dados iniciais para avaliacao

## 10. Fluxo rapido para avaliacao

1. rodar setup (`bundle install`, `db:create db:migrate db:seed`)
2. iniciar app com `bin/dev.cmd`
3. testar login em cada portal com as credenciais de seed
4. validar fluxo fim a fim:
   - cliente abre ticket e comenta
   - agente assume e atualiza status
   - administrador gerencia usuarios/clientes

---
name: security-web-data-review
version: 1.0.0
lastUpdated: 2026-05-01
description: "Revisa e endurece três controles de segurança de aplicações e dados: Row Level Security (RLS) em Supabase/Postgres, CORS por allowlist de domínios próprios, e security headers HTTP. Use quando o usuário pedir auditoria/revisão/aplicação de RLS, CORS, headers, hardening web, ou validação de exposição HTTP/browser. Sempre opera primeiro em modo read-only e só aplica mudanças após diff/plano explícito."
---

# Security Web/Data Review

## Escopo

Use esta skill para revisar estes 3 itens juntos ou isolados:

1. **RLS** — Row Level Security em Supabase/Postgres.
2. **CORS** — allowlist de origens browser dos domínios próprios.
3. **Security headers** — CSP, frame-ancestors, HSTS, nosniff, referrer-policy, permissions-policy, COOP/CORP.

## Triggers

- "ative RLS"
- "revise row level security"
- "configure CORS"
- "aceitar só nossos domínios"
- "security headers são necessários?"
- "audite headers/CORS/RLS"
- "hardening da aplicação web"
- "verifique se nossas APIs estão seguras para browser"

## Negative boundaries

NÃO usar para:

- Firewall, SSH, fail2ban, updates ou hardening do host inteiro → use `healthcheck`.
- Rotação de credenciais → usar fluxo de secrets/1Password.
- Login/reconexão de WhatsApp SAAN.
- Supabase schema migration funcional que não seja segurança.
- Mudança destrutiva em banco sem plano SQL e confirmação explícita.

## Regra-mãe

Diagnóstico antes de alteração. Para RLS, **nunca ligar RLS em massa sem policies**: isso pode derrubar a aplicação. Para CORS/headers, validar endpoint real e não quebrar webhooks server-to-server sem `Origin`.

## Configuração obrigatória: domínios do usuário

Esta skill pode incluir exemplos de domínios do mantenedor, mas **eles são exemplos**. Ao instalar ou publicar sua própria versão, substitua por seus domínios reais.

Template recomendado:

```text
OWNED_ORIGINS="https://example.com https://www.example.com https://app.example.com"
LOCAL_ORIGINS="http://127.0.0.1:18789 http://localhost:18789"
```

Regras:

- Nunca copie a allowlist do mantenedor sem revisar.
- Inclua apenas domínios que você controla.
- Não use `*` em produção.
- Loopback só vale para dashboards locais/dev.
- Webhooks server-to-server normalmente chegam sem `Origin`; CORS não deve bloquear esse caso.

Exemplo do mantenedor, para referência apenas:

- `https://sabadonaestrada.com`
- `https://www.sabadonaestrada.com`
- `https://anestech.com.br`
- `https://www.anestech.com.br`
- `https://anestex.com.br`
- `https://www.anestex.com.br`
- `https://cemad.com.br`
- `https://www.cemad.com.br`

## Workflow estruturado

### 1. Inventário read-only

SE o pedido mencionar CORS/headers:
- Mapear serviços HTTP escutando portas.
- Identificar endpoints browser vs server-to-server.
- Rodar `scripts/audit-web-security.sh` com endpoints locais conhecidos.

SE o pedido mencionar RLS:
- Identificar projeto Supabase/Postgres.
- Verificar se há `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`, Postgres URL ou acesso SQL.
- Sem acesso SQL, parar em plano/migration; não fingir que REST ativa RLS.

### 2. Classificação

Classifique cada superfície:

- **Browser public**: precisa CORS + headers.
- **Webhook server-to-server**: CORS deve permitir ausência de `Origin`; bloquear browser desconhecido.
- **Loopback-only**: menor urgência, mas headers úteis se dashboard renderiza HTML.
- **Banco público/Supabase anon**: RLS obrigatório nas tabelas expostas.

### 3. Plano antes de aplicar

Antes de qualquer alteração, mostrar:

- Arquivos/tabelas afetados.
- Diff esperado ou SQL migration.
- Risco de quebra.
- Rollback.
- Teste de validação.

### 4. Aplicação segura

SE CORS:
- Implementar allowlist explícita.
- `Origin` ausente deve continuar aceito para webhooks/server-to-server quando aplicável.
- Bloquear origem não listada com 403.

SE headers:
- Aplicar pelo servidor/proxy mais próximo da borda.
- Mínimo recomendado:
  - `X-Content-Type-Options: nosniff`
  - `Referrer-Policy: no-referrer` ou `strict-origin-when-cross-origin`
  - `X-Frame-Options: DENY` ou CSP `frame-ancestors 'none'`
  - `Content-Security-Policy`
  - `Permissions-Policy`
  - `Cross-Origin-Resource-Policy`
  - `Cross-Origin-Opener-Policy`
  - `Strict-Transport-Security` somente quando HTTPS real está na borda.

SE RLS:
- Gerar SQL por tabela.
- Habilitar RLS só junto com policy mínima necessária.
- Preferir deny-by-default e policies explícitas por role.
- Nunca usar service role em cliente/browser.

### 5. Validação obrigatória

Para CORS:
- Preflight com origem permitida → 204/200 + `Access-Control-Allow-Origin` correto.
- Preflight com origem externa → 403 ou sem CORS.
- Requisição sem Origin para webhook → continua OK, se aplicável.

Para headers:
- `curl -I` confirma headers esperados.

Para RLS:
- Query com role anon/authenticated valida permissão esperada.
- Query proibida falha.
- Service role continua reservado a backend/admin.

## Exemplos reais

### Exemplo 1 — CORS + headers em webhook

Input: "Configure CORS para aceitar apenas nossos domínios e aplique security headers."

Output esperado:
- Inventário do endpoint.
- Patch no servidor HTTP.
- Testes:
  - origem `https://sabadonaestrada.com` aceita;
  - `https://evil.example` bloqueada;
  - webhook sem Origin preservado;
  - headers presentes.

### Exemplo 2 — RLS em Supabase

Input: "Ative RLS nas nossas bases."

Output esperado:
- Dizer se há ou não acesso SQL.
- Listar tabelas e estado de RLS.
- Gerar migration SQL com `ALTER TABLE ... ENABLE ROW LEVEL SECURITY` + policies.
- Pedir confirmação antes de aplicar.

## Edge cases

- **Sem Postgres URL/psql/supabase-cli**: entregar plano e pedir/obter credencial por 1Password; não pedir segredo no chat.
- **Webhook público**: CORS não autentica webhook; se risco existir, recomendar secret/signature além de CORS.
- **WhatsApp SAAN**: CORS não se aplica à conversa WhatsApp; aplicar apenas em endpoints HTTP/browser.
- **HSTS**: não aplicar em HTTP local/loopback; aplicar no proxy HTTPS público.
- **Origem `null`**: bloquear salvo caso documentado.
- **Aplicação legada quebrando por CORS**: rollback imediato para allowlist anterior e registrar origem faltante.

## Script auxiliar

Use `scripts/audit-web-security.sh` para checagem read-only de CORS e headers. Ele não imprime secrets e não altera estado. Configure `ALLOWED_ORIGIN`, `BLOCKED_ORIGIN` e `ENDPOINTS` via environment para usar seus próprios domínios.

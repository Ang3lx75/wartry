---
type: guide
tags: [wartry, pagamentos, stripe, netlify]
created: 2026-12-04
updated: 2026-12-04
summary: Como funcionam os pagamentos online (Stripe + servidor grátis no Netlify) e como os pôr a funcionar.
---
# Pagamentos - Stripe

Pagamento online com **cartão ou MB WAY** através do **Stripe Checkout**, em **modo de teste** (dinheiro a fingir). Pagamento na entrega continua a existir.

O servidor está no **Netlify** (grátis, sem cartão), na pasta `payments/`. Não usamos Cloud Functions porque o plano Blaze pedia um pré-pagamento de 30 € (ver [[Decisões]]).

## Como funciona
1. No checkout o cliente escolhe "Cartão ou MB WAY" → a app grava a encomenda em `orders` com `paymentMethod: online` e `paid: false`.
2. A app faz `POST https://wartry-pagamentos.netlify.app/api/checkout` com o token da sessão do Firebase. O servidor confirma que a encomenda é do cliente, vai buscar os **preços aos `products`** (não confia na app) e cria a página de pagamento do Stripe.
3. A app abre essa página (no site no mesmo separador; no telemóvel no navegador). No fim o Stripe volta para `https://wartry-115ea.web.app`.
4. O Stripe chama `/api/stripe-webhook` → a encomenda fica `paid: true` (+ `paidAt`, `amountPaid`).
5. Em "As minhas encomendas" aparece "Paga" ou "Por pagar" + botão **Pagar agora**. Paga ⇒ o cliente já não cancela (o administrador reembolsa no painel do Stripe).

Os segredos (chave do Stripe e chave da conta de serviço do Firebase) ficam **só nas variáveis do Netlify**, nunca na app nem no Git.

## Ficheiros
- `payments/functions/checkout.mjs` → `/api/checkout`
- `payments/functions/stripe-webhook.mjs` → `/api/stripe-webhook`
- `payments/lib/shared.mjs` → Firebase Admin, Stripe, CORS e a criação da página de pagamento
- `payments/netlify.toml` → configuração do Netlify
- `lib/services/payment_service.dart` → `paymentsServer` tem o endereço do Netlify (muda-o se o nome do site for outro)

## Pôr a funcionar (uma vez)
1. **Stripe**: criar conta em stripe.com (fica em modo de teste). *Programadores → Chaves de API* → copiar a **chave secreta** `sk_test_…`.
2. **Firebase**: ⚙️ → *Definições do projeto* → *Contas de serviço* → **Gerar nova chave privada**. Descarrega um `.json` — é secreto: não o ponhas na pasta do projeto nem no Git.
3. **Netlify**: criar conta em netlify.com (grátis). No PowerShell: `cd payments`, `npx netlify-cli login`, `npx netlify-cli sites:create --name wartry-pagamentos`.
4. No painel do Netlify → site `wartry-pagamentos` → *Site configuration → Environment variables* → criar (âmbito *Functions*):
   - `STRIPE_SECRET_KEY` = `sk_test_…`
   - `FIREBASE_SERVICE_ACCOUNT` = o conteúdo **inteiro** do `.json` do passo 2
   - `STRIPE_WEBHOOK_SECRET` = `temp` (por agora)
5. Publicar: `npx netlify-cli deploy --prod` (dentro de `payments/`).
6. Stripe → *Programadores → Webhooks → Adicionar destino*: URL `https://wartry-pagamentos.netlify.app/api/stripe-webhook`, eventos `checkout.session.completed` e `checkout.session.async_payment_succeeded`. Copiar o **segredo de assinatura** `whsec_…`, pô-lo em `STRIPE_WEBHOOK_SECRET` no Netlify e publicar outra vez.
7. MB WAY: Stripe → *Definições → Métodos de pagamento* → ativar **MB WAY** (se a conta o tiver). Sem isso só aparece cartão.
8. Publicar `firestore.rules` na consola e republicar o site (ver [[Próximos passos]]).

## Problemas que já apareceram
- O Netlify criou o site **privado** (página de login em vez da resposta): *Manage → Who can see it → Public*.
- Erro `require() of ES Module … jose`: a `jwks-rsa` 4 não corre no Node do Netlify → `overrides` no `payments/package.json` fixa a **3.2.2**. Também há `AWS_LAMBDA_JS_RUNTIME=nodejs22.x` nas variáveis.
- Depois de mudar uma variável no Netlify é preciso publicar outra vez.

## Testar
- Cartão de teste do Stripe: `4242 4242 4242 4242`, qualquer data futura, qualquer CVC.
- Logs: painel do Netlify → *Logs → Functions*.

## Passar para dinheiro a sério (mais tarde)
Ativar a conta no Stripe (dados e IBAN), trocar `STRIPE_SECRET_KEY` pela `sk_live_…`, criar um webhook novo em modo live e atualizar `STRIPE_WEBHOOK_SECRET`.

Ver também: [[Firestore - Produtos]], [[Firebase - Configurar]], [[Decisões]]

// Partes comuns do servidor de pagamentos (Netlify Functions).
//
// Variáveis de ambiente (definidas no Netlify, nunca no Git):
//   STRIPE_SECRET_KEY        → sk_test_… (ou sk_live_… mais tarde)
//   STRIPE_WEBHOOK_SECRET    → whsec_… (do webhook criado no Stripe)
//   FIREBASE_SERVICE_ACCOUNT → o JSON inteiro da chave da conta de serviço

import {initializeApp, cert, getApps} from "firebase-admin/app";
import {getAuth} from "firebase-admin/auth";
import {getFirestore, FieldValue} from "firebase-admin/firestore";
import Stripe from "stripe";

export {FieldValue};

/** O site da loja: o Stripe volta para aqui no fim do pagamento. */
export const SITE = "https://wartry-115ea.web.app";

const ALLOWED_ORIGINS = [SITE, "https://wartry-115ea.firebaseapp.com"];

/** Erro com uma mensagem que se pode mostrar ao cliente. */
export class PublicError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

function env(name) {
  const value = process.env[name];
  if (!value) throw new Error(`Falta a variável de ambiente ${name}`);
  return value;
}

/** Firebase com permissões de servidor (não passa pelas regras). */
export function firebase() {
  if (getApps().length === 0) {
    const account = JSON.parse(env("FIREBASE_SERVICE_ACCOUNT"));
    initializeApp({credential: cert(account), projectId: account.project_id});
  }
  return {auth: getAuth(), db: getFirestore()};
}

export function stripe() {
  return new Stripe(env("STRIPE_SECRET_KEY"));
}

export function webhookSecret() {
  return env("STRIPE_WEBHOOK_SECRET");
}

/** Deixa o site da loja (e o `flutter run -d chrome`) chamar o servidor. */
export function corsHeaders(req) {
  const origin = req.headers.get("origin") || "";
  const allowed = ALLOWED_ORIGINS.includes(origin) ||
    /^http:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/.test(origin);
  if (!allowed) return {"Vary": "Origin"};
  return {
    "Access-Control-Allow-Origin": origin,
    "Access-Control-Allow-Headers": "authorization, content-type",
    "Access-Control-Allow-Methods": "POST, OPTIONS",
    "Vary": "Origin",
  };
}

export function json(req, status, body) {
  return new Response(JSON.stringify(body), {
    status,
    headers: {"content-type": "application/json", ...corsHeaders(req)},
  });
}

/**
 * Cria a página de pagamento do Stripe para a encomenda [orderId] do
 * cliente [uid]. Os preços vêm dos produtos da loja, não do que a app
 * escreveu na encomenda. Devolve o link da página.
 */
export async function createCheckout({db, uid, email, orderId}) {
  if (typeof orderId !== "string" || orderId.length === 0) {
    throw new PublicError(400, "Falta a encomenda.");
  }
  const orderRef = db.collection("orders").doc(orderId);
  const snap = await orderRef.get();
  if (!snap.exists || snap.get("userId") !== uid) {
    throw new PublicError(404, "Encomenda não encontrada.");
  }
  const order = snap.data();
  if (order.paymentMethod !== "online") {
    throw new PublicError(409, "Esta encomenda é para pagar na entrega.");
  }
  if (order.paid === true) {
    throw new PublicError(409, "Esta encomenda já está paga.");
  }
  if (order.status !== "pendente") {
    throw new PublicError(409, "Esta encomenda já não pode ser paga.");
  }

  const lines = Array.isArray(order.lines) ? order.lines : [];
  if (lines.length === 0) {
    throw new PublicError(409, "A encomenda está vazia.");
  }
  const ids = [...new Set(lines.map((l) => String(l.productId || "")))];
  if (ids.some((id) => id.length === 0)) {
    throw new PublicError(409, "Há uma peça sem produto.");
  }
  const products = await db.getAll(
      ...ids.map((id) => db.collection("products").doc(id)));
  const priceOf = new Map();
  for (const p of products) {
    const price = p.exists ? p.get("price") : undefined;
    if (typeof price !== "number" || !(price > 0)) {
      throw new PublicError(409, "Um dos produtos já não está à venda.");
    }
    priceOf.set(p.id, price);
  }

  const lineItems = lines.map((l) => {
    const quantity = Number(l.quantity);
    if (!Number.isInteger(quantity) || quantity < 1 || quantity > 99) {
      throw new PublicError(409, "Quantidade inválida.");
    }
    return {
      quantity,
      price_data: {
        currency: "eur",
        unit_amount: Math.round(priceOf.get(String(l.productId)) * 100),
        product_data: {name: `${l.name || "Peça"} (${l.size || "-"})`},
      },
    };
  });

  const session = await stripe().checkout.sessions.create({
    mode: "payment",
    line_items: lineItems,
    // Sem `payment_method_types`: os métodos (cartão, MB WAY…) escolhem-se
    // no painel do Stripe → Definições → Métodos de pagamento.
    client_reference_id: orderId,
    metadata: {orderId, userId: uid},
    payment_intent_data: {metadata: {orderId, userId: uid}},
    customer_email: email || undefined,
    locale: "pt",
    success_url: `${SITE}/?pagamento=ok&encomenda=${orderId}`,
    cancel_url: `${SITE}/?pagamento=cancelado&encomenda=${orderId}`,
  });

  await orderRef.update({stripeSessionId: session.id});
  return session.url;
}

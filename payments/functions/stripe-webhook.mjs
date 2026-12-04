// POST /api/stripe-webhook — chamado pelo Stripe.
// Quando o pagamento fica feito, marca a encomenda como paga.

import {FieldValue, firebase, stripe, webhookSecret} from "../lib/shared.mjs";

const PAID_EVENTS = [
  "checkout.session.completed",
  "checkout.session.async_payment_succeeded",
];

export default async (req) => {
  if (req.method !== "POST") {
    return new Response("Método não permitido", {status: 405});
  }

  let event;
  try {
    // Confirma que o pedido vem mesmo do Stripe (assinatura).
    event = stripe().webhooks.constructEvent(
        await req.text(),
        req.headers.get("stripe-signature") || "",
        webhookSecret(),
    );
  } catch (e) {
    console.warn("Webhook com assinatura inválida:", e.message);
    return new Response("Assinatura inválida", {status: 400});
  }

  if (PAID_EVENTS.includes(event.type)) {
    const session = event.data.object;
    const orderId = session.metadata?.orderId;
    if (session.payment_status === "paid" && orderId) {
      const orderRef = firebase().db.collection("orders").doc(orderId);
      const snap = await orderRef.get();
      if (!snap.exists) {
        console.error("Pagamento de uma encomenda que não existe:", orderId);
      } else {
        if (snap.get("status") === "cancelada") {
          // Pagou depois de cancelar: o administrador tem de reembolsar.
          console.warn("Encomenda cancelada foi paga — reembolsar:", orderId);
        }
        await orderRef.update({
          paid: true,
          paidAt: FieldValue.serverTimestamp(),
          amountPaid: (session.amount_total || 0) / 100,
          stripePaymentIntent: session.payment_intent || null,
        });
      }
    }
  }
  return Response.json({received: true});
};

export const config = {path: "/api/stripe-webhook"};

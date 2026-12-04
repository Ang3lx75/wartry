// POST /api/checkout  { orderId }  com  Authorization: Bearer <token do Firebase>
// → { url } da página de pagamento do Stripe.

import {
  PublicError, corsHeaders, createCheckout, firebase, json,
} from "../lib/shared.mjs";

export default async (req) => {
  if (req.method === "OPTIONS") {
    return new Response(null, {status: 204, headers: corsHeaders(req)});
  }
  if (req.method !== "POST") {
    return json(req, 405, {error: "Método não permitido."});
  }
  try {
    const header = req.headers.get("authorization") || "";
    const token = header.startsWith("Bearer ") ? header.slice(7) : "";
    if (!token) throw new PublicError(401, "Tens de entrar na tua conta.");

    const {auth, db} = firebase();
    let user;
    try {
      user = await auth.verifyIdToken(token);
    } catch {
      throw new PublicError(401, "A sessão expirou. Volta a entrar.");
    }

    let body = {};
    try {
      body = await req.json();
    } catch {
      // corpo vazio ou inválido → "Falta a encomenda."
    }
    const url = await createCheckout({
      db,
      uid: user.uid,
      email: user.email,
      orderId: body?.orderId,
    });
    return json(req, 200, {url});
  } catch (e) {
    if (e instanceof PublicError) {
      return json(req, e.status, {error: e.message});
    }
    console.error("Falhou criar o pagamento", e);
    return json(req, 500, {error: "Erro no servidor de pagamentos."});
  }
};

export const config = {path: "/api/checkout"};

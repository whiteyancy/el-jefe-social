import { createClient } from "npm:@supabase/supabase-js@2";
import webpush from "npm:web-push@3.6.7";

const cors = {
 "Access-Control-Allow-Origin": "*",
 "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
 "Access-Control-Allow-Methods": "POST, OPTIONS"
};
Deno.serve(async (req) => {
 if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
 if (req.method !== "POST") return new Response("Method not allowed", { status: 405, headers: cors });
 try {
  const authHeader = req.headers.get("Authorization") || "";
  const jwt = authHeader.replace(/^Bearer\s+/i, "");
  if (!jwt) return Response.json({ error: "Sign in required" }, { status: 401, headers: cors });
  const url = Deno.env.get("SUPABASE_URL")!;
  const anon = Deno.env.get("SUPABASE_ANON_KEY")!;
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const callerClient = createClient(url, anon, { global: { headers: { Authorization: `Bearer ${jwt}` } } });
  const { data: authData, error: authError } = await callerClient.auth.getUser(jwt);
  if (authError || !authData.user) return Response.json({ error: "Invalid session" }, { status: 401, headers: cors });
  const { to, mode, offer, fromName } = await req.json();
  if (typeof to !== "string" || to === authData.user.id || !["audio", "video"].includes(mode) || !offer || typeof offer !== "object") {
   return Response.json({ error: "Invalid call invitation" }, { status: 400, headers: cors });
  }
  const admin = createClient(url, serviceKey);
  const { data: invite, error: inviteError } = await admin.from("jefe_call_invites").insert({
   caller_id: authData.user.id, recipient_id: to,
   caller_name: String(fromName || "An EL JEFE member").slice(0, 80),
   mode, offer, status: "pending"
  }).select("id").single();
  if (inviteError) throw inviteError;
  const { data: rows, error: subError } = await admin.from("jefe_push_subscriptions").select("subscription").eq("user_id", to);
  if (subError) throw subError;
  const publicKey = Deno.env.get("VAPID_PUBLIC_KEY")!;
  const privateKey = Deno.env.get("VAPID_PRIVATE_KEY")!;
  const subject = Deno.env.get("VAPID_SUBJECT") || "https://whiteyancy.github.io/el-jefe-social/";
  webpush.setVapidDetails(subject, publicKey, privateKey);
  const pushPayload = JSON.stringify({
   title: mode === "video" ? "Incoming EL JEFE video call 👑" : "Incoming EL JEFE call 👑",
   body: `${String(fromName || "An EL JEFE member").slice(0, 80)} is calling you`,
   inviteId: invite.id,
   tag: "jefe-call-" + invite.id,
   url: `./?incomingCall=${invite.id}`
  });
  const results = await Promise.allSettled((rows || []).map(async row => {
   try { await webpush.sendNotification(row.subscription, pushPayload, { TTL: 90 }); }
   catch (error) {
    if ([404, 410].includes(error?.statusCode)) {
     await admin.from("jefe_push_subscriptions").delete().eq("endpoint", row.subscription.endpoint);
    }
    throw error;
   }
  }));
  const delivered = results.filter(x => x.status === "fulfilled").length;
  return Response.json({ ok: true, inviteId: invite.id, subscriptions: (rows || []).length, delivered }, { headers: cors });
 } catch (error) {
  console.error("jefe-call-push:", error);
  return Response.json({ error: error?.message || "Could not send call alert" }, { status: 500, headers: cors });
 }
});

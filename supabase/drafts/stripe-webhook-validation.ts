import Stripe from "npm:stripe@17";
// Test-only validation stage. Deliberately does not acknowledge valid events
// until atomic reconciliation is implemented, so Stripe can retry.
Deno.serve(async req => {
 if(req.method !== "POST") return new Response("Method not allowed",{status:405});
 const key=Deno.env.get("STRIPE_SECRET_KEY");
 const signing=Deno.env.get("STRIPE_WEBHOOK_SECRET");
 if(!key?.startsWith("sk_test_") || !signing?.startsWith("whsec_")) return new Response("Test configuration required",{status:503});
 const signature=req.headers.get("stripe-signature");
 if(!signature) return new Response("Missing signature",{status:400});
 const stripe=new Stripe(key,{httpClient:Stripe.createFetchHttpClient()});
 let event:Stripe.Event;
 try {
   event=await stripe.webhooks.constructEventAsync(await req.text(),signature,signing,300,Stripe.createSubtleCryptoProvider());
 } catch {
   return new Response("Invalid signature",{status:400});
 }
 if(event.livemode) return new Response("Live event rejected",{status:400});
 // Do not grant entitlements or acknowledge events in this draft.
 // Next: verify price and account binding, serialize reconciliation,
 // retrieve current Stripe state and atomically update test membership.
 return new Response("Reconciliation not implemented",{status:503});
});

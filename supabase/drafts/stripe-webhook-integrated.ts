import Stripe from "npm:stripe@17";
import {createClient} from "npm:@supabase/supabase-js@2";
// Integration draft: checkout completion only. No deployment until renewal,
// cancellation, stale-state protection and duplicate subscription tests pass.
Deno.serve(async req=>{
 if(req.method!=="POST") return new Response("Method not allowed",{status:405});
 const key=Deno.env.get("STRIPE_SECRET_KEY"), signing=Deno.env.get("STRIPE_WEBHOOK_SECRET"), price=Deno.env.get("STRIPE_PRICE_ID"), url=Deno.env.get("SUPABASE_URL"), service=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
 if(Deno.env.get("KYOTO_TEST_WEBHOOK_ENABLED")!=="true" || !key?.startsWith("sk_test_") || !signing || !price || !url || !service) return new Response("Disabled",{status:503});
 const stripe=new Stripe(key,{httpClient:Stripe.createFetchHttpClient()});
 let event:Stripe.Event;
 try{event=await stripe.webhooks.constructEventAsync(await req.text(),req.headers.get("stripe-signature")||"",signing,300,Stripe.createSubtleCryptoProvider());}catch{return new Response("Invalid signature",{status:400});}
 if(event.livemode) return new Response("Live event rejected",{status:400});
 if(event.type==="customer.subscription.updated" || event.type==="customer.subscription.deleted") {
  try {
   const subscription=event.data.object;
   if(subscription.livemode) return new Response("Live subscription rejected",{status:400});
   const admin=createClient(url,service,{auth:{persistSession:false,autoRefreshToken:false}});
   const {data:binding,error}=await admin.from("test_subscription_bindings").select("subscription_id").eq("subscription_id",subscription.id).maybeSingle();
   if(error || !binding) return new Response("Binding pending",{status:503});
   const {error:queueError}=await admin.rpc("enqueue_test_reconciliation",{p_subscription_id:subscription.id});
   return new Response(queueError?"Queue unavailable":"Queued",{status:queueError?503:200});
  } catch {return new Response("Retry later",{status:503});}
 }
 if(event.type!=="checkout.session.completed") return new Response("Not implemented",{status:503});
 try{
 const session=await stripe.checkout.sessions.retrieve(event.data.object.id);
 const subId=typeof session.subscription==="string"?session.subscription:session.subscription?.id;
 const customer=typeof session.customer==="string"?session.customer:session.customer?.id;
 if(session.livemode || session.mode!=="subscription" || session.payment_status!=="paid" || !subId || !customer) return new Response("Unsupported session",{status:422});
 const admin=createClient(url,service,{auth:{persistSession:false,autoRefreshToken:false}});
 const {data:b,error}=await admin.from("test_checkout_bindings").select("user_id").eq("session_id",session.id).single();
 if(error || !b || session.client_reference_id!==b.user_id) return new Response("Binding unavailable",{status:503});
 const s=await stripe.subscriptions.retrieve(subId);
 const item=s.items.data[0];
 if(s.livemode || s.metadata.user_id!==b.user_id || (typeof s.customer==="string"?s.customer:s.customer.id)!==customer || s.items.data.length!==1 || s.items.has_more || item.price.id!==price || item.price.livemode || item.price.currency!=="jpy" || item.price.unit_amount!==500 || item.price.recurring?.interval!=="month" || item.price.recurring.interval_count!==1 || item.quantity!==1) return new Response("Invalid subscription",{status:422});
 const end=(s as unknown as {current_period_end?:number}).current_period_end;
 if(!end || !Number.isFinite(end)) return new Response("Period unavailable",{status:503});
 const {error:queueError}=await admin.rpc("bind_and_enqueue_test_subscription",{p_session_id:session.id,p_user_id:b.user_id,p_subscription_id:subId,p_customer_id:customer});
 if(queueError) return new Response("Queue unavailable",{status:503});
 return new Response("Queued",{status:200});
 }catch{return new Response("Retry later",{status:503});}
});

import { createClient } from "npm:@supabase/supabase-js@2";
import Stripe from "npm:stripe@17";

const origin = "https://taka738m.github.io";
const returnUrl = origin + "/kyoto-ibuki/kyoto_first.html";
const cors = {"Access-Control-Allow-Origin":origin,"Access-Control-Allow-Headers":"authorization, apikey, content-type, x-client-info","Access-Control-Allow-Methods":"POST, OPTIONS","Vary":"Origin"};
const json = (body:unknown,status=200) => new Response(JSON.stringify(body),{status,headers:{...cors,"Content-Type":"application/json"}});
Deno.serve(async req => {
  if(req.headers.get("origin") && req.headers.get("origin") !== origin) return json({error:"Forbidden"},403);
  if(req.method === "OPTIONS") return new Response(null,{status:204,headers:cors});
  if(req.method !== "POST") return json({error:"Method not allowed"},405);
  try {
    const token = req.headers.get("authorization")?.match(/^Bearer (.+)$/i)?.[1];
    if(!token) return json({error:"Sign in required"},401);
    const url = Deno.env.get("SUPABASE_URL");
    const anon = Deno.env.get("SUPABASE_ANON_KEY");
    const secret = Deno.env.get("STRIPE_SECRET_KEY");
    const priceId = Deno.env.get("STRIPE_PRICE_ID");
    const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    if(!serviceKey || Deno.env.get("KYOTO_TEST_CHECKOUT_ENABLED") !== "true") return json({error:"Test checkout disabled"},503);
    if(!url || !anon || !secret?.startsWith("sk_test_") || !priceId) return json({error:"Test configuration required"},503);
    const client = createClient(url,anon,{auth:{persistSession:false,autoRefreshToken:false}});
    const {data:{user},error} = await client.auth.getUser(token);
    if(error || !user || !user.email || !user.email_confirmed_at) return json({error:"Verified sign in required"},401);
    const stripe = new Stripe(secret,{httpClient:Stripe.createFetchHttpClient()});
    const price = await stripe.prices.retrieve(priceId);
    if(price.livemode || !price.active || price.currency !== "jpy" || price.unit_amount !== 500 || price.recurring?.interval !== "month" || price.recurring.interval_count !== 1) return json({error:"Invalid test price"},503);
    const session = await stripe.checkout.sessions.create({
      mode:"subscription",line_items:[{price:priceId,quantity:1}],
      customer_email:user.email,client_reference_id:user.id,
      metadata:{user_id:user.id},subscription_data:{metadata:{user_id:user.id}},
      success_url:returnUrl+"?checkout=test_success",cancel_url:returnUrl+"?checkout=cancel"
    },{idempotencyKey:"kyoto-test-"+user.id+"-"+Math.floor(Date.now()/300000)});
    if(!session.url || session.livemode) return json({error:"Checkout unavailable"},502);
    const admin = createClient(url,serviceKey,{auth:{persistSession:false,autoRefreshToken:false}});
    const {error:bindingError} = await admin.from("test_checkout_bindings").upsert({session_id:session.id,user_id:user.id},{onConflict:"session_id",ignoreDuplicates:true});
    if(bindingError) return json({error:"Checkout binding unavailable"},503);
    const {data:binding,error:readError} = await admin.from("test_checkout_bindings").select("user_id").eq("session_id",session.id).single();
    if(readError || binding?.user_id !== user.id) return json({error:"Checkout binding mismatch"},503);
    return json({url:session.url,test:true});
  } catch { return json({error:"Checkout unavailable"},500); }
});

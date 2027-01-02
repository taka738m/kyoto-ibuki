import Stripe from "npm:stripe@17";
import {createClient} from "npm:@supabase/supabase-js@2";
import {readTestSubscription} from "./read-test-subscription.ts";
// Internal worker helper only. No public HTTP endpoint; not deployed.
export async function reconcileTestSubscription(subscriptionId:string) {
 const key=Deno.env.get("STRIPE_SECRET_KEY"), price=Deno.env.get("STRIPE_PRICE_ID"), url=Deno.env.get("SUPABASE_URL"), service=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
 if(Deno.env.get("KYOTO_TEST_RECONCILIATION_ENABLED")!=="true" || !key?.startsWith("sk_test_") || !price || !url || !service) throw new Error("Disabled");
 const admin=createClient(url,service,{auth:{persistSession:false,autoRefreshToken:false}});
 const {data:q,error:qe}=await admin.from("test_reconciliation_queue").select("generation,completed_generation").eq("subscription_id",subscriptionId).single();
 if(qe || !q || !Number.isSafeInteger(q.generation) || !Number.isSafeInteger(q.completed_generation)) throw new Error("Queue unavailable");
 if(q.completed_generation>=q.generation) return "already-completed";
 const {data:b,error:be}=await admin.from("test_subscription_bindings").select("session_id,customer_id").eq("subscription_id",subscriptionId).single();
 if(be || !b) throw new Error("Subscription binding unavailable");
 const {data:c,error:ce}=await admin.from("test_checkout_bindings").select("user_id").eq("session_id",b.session_id).single();
 if(ce || !c) throw new Error("Checkout binding unavailable");
 const stripe=new Stripe(key,{httpClient:Stripe.createFetchHttpClient()});
 const snapshot=await readTestSubscription(stripe,subscriptionId,price,c.user_id,b.customer_id);
 const {data:applied,error}=await admin.rpc("finish_test_reconciliation",{p_generation:q.generation,...snapshot});
 if(error) throw new Error("Reconciliation failed");
 return applied===true?"applied":"superseded";
}
// Requires a trusted scheduler, retry policy, subscription lifecycle notifications,
// and isolated database integration tests before deployment.

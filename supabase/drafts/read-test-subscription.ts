// Draft helper: validates a current Stripe test subscription before reconciliation.
// Not a deployed endpoint. Caller must serialize per user and verify checkout binding.
import Stripe from "npm:stripe@17";
export async function readTestSubscription(stripe:Stripe, subscriptionId:string, expectedPrice:string, expectedUser:string, expectedCustomer:string) {
 const s=await stripe.subscriptions.retrieve(subscriptionId);
 const customer=typeof s.customer==="string"?s.customer:s.customer.id;
 if(s.livemode || customer!==expectedCustomer || s.metadata.user_id!==expectedUser ||
 s.items.data.length!==1 || s.items.has_more) throw new Error("Subscription binding mismatch");
 const item=s.items.data[0];
 if(item.price.id!==expectedPrice || item.price.livemode || item.price.currency!=="jpy" ||
 item.price.unit_amount!==500 || item.price.recurring?.interval!=="month" ||
 item.price.recurring.interval_count!==1 || item.quantity!==1) throw new Error("Unexpected price");
 // Stripe API versions differ: verify the period field against pinned API before deployment.
 const period=(s as unknown as {current_period_end?:number}).current_period_end ??
 (item as unknown as {current_period_end?:number}).current_period_end;
 if(typeof period!=="number" || !Number.isFinite(period) || period<=0) throw new Error("Missing period");
 return {p_user_id:expectedUser,p_customer_id:customer,p_subscription_id:s.id,
 p_status:s.status,p_period_end:new Date(period*1000).toISOString()};
}

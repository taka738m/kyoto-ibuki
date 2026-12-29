// Server-only prototype. Requires Stripe SDK, configured secret and durable event queue.
export function createWebhookHandler({stripe, signingSecret, liveMode, enqueueOnce}) {
  if (!stripe || !signingSecret || typeof liveMode !== 'boolean' || typeof enqueueOnce !== 'function') throw new Error('Missing configuration');
  const supported = new Set(['checkout.session.completed','invoice.paid','invoice.payment_failed','customer.subscription.updated','customer.subscription.deleted','charge.refunded','charge.dispute.created']);
  return async function handle(request) {
    if (request.method !== 'POST') return new Response('Method not allowed',{status:405});
    const signature = request.headers.get('stripe-signature');
    if (!signature) return new Response('Missing signature',{status:400});
    let event;
    try {
      const raw = new Uint8Array(await request.arrayBuffer());
      event = await stripe.webhooks.constructEventAsync(raw,signature,signingSecret);
    } catch {
      return new Response('Invalid signature',{status:400});
    }
    if (event.livemode !== liveMode) return new Response('Wrong environment',{status:400});
    if (!supported.has(event.type)) return new Response('Ignored',{status:200});
    try {
      // Must atomically persist event ID and payload before acknowledging.
      // Worker must reconcile current Stripe state, not grant access from this payload alone.
      await enqueueOnce(event.id,event);
      return new Response('Accepted',{status:200});
    } catch {
      return new Response('Retry later',{status:503});
    }
  };
}

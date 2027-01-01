# Stripe test integration: deployment and acceptance checklist

Status: source preparation only; no live billing.
Test price: price_1Uro1IRynMxt63ajKcoTV6KN (JPY 500/month; verify in Stripe).
1. Review existing memberships schema and RLS. Keep writes server-only.
2. Deploy create-checkout-session from repository using Supabase CLI or dashboard. Verify user JWT inside function. Configure STRIPE_PRICE_ID and test-only STRIPE_SECRET_KEY in Supabase secrets, never in GitHub or chat.
3. Before enabling checkout UI, implement a signed Stripe webhook. Verify raw request body using endpoint signing secret; reject live events and unexpected prices. Retrieve current subscription from Stripe; validate user binding and customer/subscription ownership. Handle checkout completion, subscription changes/deletion, invoice payment failure and recovery. Use an atomic database transaction for event deduplication and entitlement update. Prevent stale events and duplicate subscriptions from overwriting newer valid state.
4. Apply reviewed migration only after verifying existing schema. Test authenticated entitlement RPC with two different accounts and anonymous access.
5. Test success, cancel, repeated checkout, renewal, failed payment, recovery, cancellation at period end, immediate cancellation, refund policy, replay and out-of-order notifications. Verify no entitlement from redirect alone.
6. Keep paid assets private and enforce entitlement server-side. No public checkout button until above passes.
7. Production requires separate live configuration and explicit operator approval.

No secret keys are included. No deployment or payment has been performed.

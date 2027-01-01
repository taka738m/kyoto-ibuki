# Checkout test cases
Run against an isolated Supabase test project with Stripe test credentials.
| Case | Expected |
|---|---|
| OPTIONS from app origin | 204 and CORS headers |
| POST without JWT | 401 |
| POST with invalid JWT | 401 |
| Unconfirmed account | 401 |
| Live Stripe key | 503, no session |
| Wrong currency, amount or interval | 503, no session |
| Verified user, valid test price | 200, test checkout URL |
| Repeat request in same five-minute window | Same Stripe session or safe error |
| Visit success URL without payment | No entitlement |
| Cross-account entitlement read | No other user's data |
All cases pending execution. Checkout currently does not prevent repeat subscriptions across windows; resolve before enabling UI. Webhook and entitlement integration remain incomplete.

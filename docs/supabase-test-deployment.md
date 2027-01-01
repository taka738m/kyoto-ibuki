# Supabase test deployment from GitHub
Use a separate test Supabase project; do not reuse production membership data.
Prerequisites: Supabase CLI, project access, test Stripe price and signing secret.
From a trusted computer, clone repository and run supabase login and supabase link --project-ref TEST_PROJECT_REF.
Review migrations against the actual test schema before applying. Drafts under supabase/drafts are intentionally not deployed.
Deploy checkout only: supabase functions deploy create-checkout-session --project-ref TEST_PROJECT_REF
Configure STRIPE_SECRET_KEY (sk_test_), STRIPE_PRICE_ID in the Supabase dashboard secrets. Never commit keys.
Keep checkout UI disabled until signed webhook, trusted checkout binding, serialized reconciliation, separate test entitlement storage and access-control tests are complete.
Do not deploy webhook drafts or run db push indiscriminately.
Acceptance: unauthenticated checkout rejected; confirmed test user receives test URL; live key rejected; wrong price rejected; no entitlement granted by redirect.
For automation, use a manually approved GitHub Actions environment and scoped Supabase credentials after operator approval. No workflow enabled yet.

-- PostgreSQL prototype. Apply only to a private server database.
-- Authentication provider must supply a verified stable user ID.
CREATE TABLE members (
  user_id text PRIMARY KEY,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE stripe_customers (
  live_mode boolean NOT NULL,
  customer_id text NOT NULL,
  user_id text NOT NULL REFERENCES members(user_id),
  PRIMARY KEY (live_mode, customer_id),
  UNIQUE (live_mode, user_id)
);
CREATE TABLE subscriptions (
  live_mode boolean NOT NULL,
  subscription_id text NOT NULL,
  customer_id text NOT NULL,
  price_id text NOT NULL,
  status text NOT NULL,
  paid_through timestamptz,
  verified boolean NOT NULL DEFAULT false,
  revoked boolean NOT NULL DEFAULT false,
  updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (live_mode, subscription_id),
  FOREIGN KEY (live_mode, customer_id) REFERENCES stripe_customers(live_mode, customer_id)
);
CREATE TABLE stripe_event_inbox (
  live_mode boolean NOT NULL,
  event_id text NOT NULL,
  event_type text NOT NULL,
  payload jsonb NOT NULL,
  received_at timestamptz NOT NULL DEFAULT now(),
  processed_at timestamptz,
  attempts integer NOT NULL DEFAULT 0 CHECK (attempts >= 0),
  PRIMARY KEY (live_mode, event_id)
);
CREATE INDEX stripe_event_pending ON stripe_event_inbox(received_at) WHERE processed_at IS NULL;
-- Inbox insertion must use INSERT ... ON CONFLICT DO NOTHING within a durable transaction.
-- Workers must reconcile verified Stripe state and update subscription and inbox atomically.
-- Restrict all tables to trusted backend roles; no public client access.
-- Define retention/deletion policies before deployment; do not store card numbers.

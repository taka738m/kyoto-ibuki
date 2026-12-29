// Server-side policy prototype. Input must come from authenticated, verified server records.
// No client-provided payment status is trusted. No Stripe integration is included.
export function hasPremium(record, {userId, priceId, liveMode, now = Date.now()} = {}) {
  if (!record || !userId || !priceId || typeof liveMode !== 'boolean' || !Number.isFinite(now)) return false;
  return record.userId === userId &&
    record.priceId === priceId &&
    record.liveMode === liveMode &&
    record.verified === true &&
    record.revoked === false &&
    ['active','canceled','past_due'].includes(record.status) &&
    Number.isFinite(record.paidThroughMs) &&
    record.paidThroughMs > now;
}
// Canceled or past-due accounts retain only an already verified paid period.
// Refunds and disputes require server-side revocation/reconciliation.

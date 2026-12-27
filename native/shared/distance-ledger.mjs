// Shared distance ledger prototype. Pure JS; no network or health permissions.
// Keep one daily high-water mark across destinations to prevent double credit.
export function applyDailyDistance(state, sample, destination) {
  if (!sample || !/^\d{4}-\d{2}-\d{2}$/.test(sample.date) ||
      !Number.isFinite(sample.km) || sample.km < 0 ||
      !Object.prototype.hasOwnProperty.call(state.distances, destination)) {
    throw new Error("Invalid distance sample or destination");
  }
  const mm = Math.round(sample.km * 1000000);
  if (!Number.isSafeInteger(mm)) throw new Error("Distance out of range");
  const previous = state.dailyMillimeters[sample.date] ?? 0;
  const delta = Math.max(0, mm - previous);
  return {
    addedKm: delta / 1000000,
    state: {
      distances: {...state.distances, [destination]: state.distances[destination] + delta / 1000000},
      dailyMillimeters: {...state.dailyMillimeters, [sample.date]: Math.max(previous, mm)}
    }
  };
}

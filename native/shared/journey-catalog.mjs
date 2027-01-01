// Shared catalog reader; no health data or network requests.
export function parseJourneyCatalog(raw) {
  const catalog = typeof raw === "string" ? JSON.parse(raw) : raw;
  if (catalog?.schemaVersion !== 1 || !Array.isArray(catalog.series)) throw new Error("Unsupported catalog");
  const ids = new Set();
  const seriesIds = new Set();
  const destinations = new Map();
  for (const series of catalog.series) {
    if (typeof series.id !== "string" || !series.id || seriesIds.has(series.id) || !Array.isArray(series.destinations)) throw new Error("Invalid series");
    seriesIds.add(series.id);
    const legacyIds = new Set();
    for (const d of series.destinations) {
      if (typeof d.legacyId !== "string" || !d.legacyId || legacyIds.has(d.legacyId) || d.id !== series.id + ":" + d.legacyId || ids.has(d.id) || !Number.isFinite(d.goalKm) || d.goalKm <= 0 || !d.name?.ja || !d.name?.en) throw new Error("Invalid destination");
      legacyIds.add(d.legacyId);
      ids.add(d.id);
      destinations.set(d.id, {...d, seriesId: series.id});
    }
  }
  return destinations;
}
export function journeyProgress(destination, distanceKm) {
  if (!destination || !Number.isFinite(destination.goalKm) || destination.goalKm <= 0 || !Number.isFinite(distanceKm) || distanceKm < 0) throw new Error("Invalid progress");
  return Math.min(1, distanceKm / destination.goalKm);
}

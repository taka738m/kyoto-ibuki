import {parseJourneyCatalog} from "./journey-catalog.mjs";
// Read-only adapter: never modifies stored walking records.
export function adaptWebPlaces(legacyPlaces, rawCatalog, seriesId = "kyoto-001") {
  const entries = [...parseJourneyCatalog(rawCatalog).values()].filter(d=>d.seriesId===seriesId);
  if (entries.length !== Object.keys(legacyPlaces).length) throw new Error("Destination count mismatch");
  const result = {};
  for (const d of entries) {
    if (!Object.prototype.hasOwnProperty.call(legacyPlaces,d.legacyId) || legacyPlaces[d.legacyId].goal !== d.goalKm) throw new Error("Legacy goal mismatch");
    result[d.legacyId] = {...legacyPlaces[d.legacyId], goal:d.goalKm, catalogId:d.id, localizedName:d.name};
  }
  return result;
}

import Foundation
import HealthKit

// Prototype: add HealthKit capability and NSHealthShareUsageDescription
// to the iOS app target before using. Read-only; no network transmission.
final class WalkingDistance {
    private let store = HKHealthStore()
    enum Failure: Error { case unavailable, authorizationRequestFailed, noReadableData }
    struct DailyDistance: Codable {
        let date: String
        let km: Double
    }

    func requestAccess(completion: @escaping (Result<Void, Error>) -> Void) {
        guard HKHealthStore.isHealthDataAvailable(),
              let type = HKQuantityType.quantityType(forIdentifier: .distanceWalkingRunning)
        else { completion(.failure(Failure.unavailable)); return }
        store.requestAuthorization(toShare: [], read: [type]) { success, error in
            if let error = error { completion(.failure(error)) }
            else if success { completion(.success(())) }
            else { completion(.failure(Failure.authorizationRequestFailed)) }
        }
        // Success means the request completed, not that read permission was granted.
    }

    func today(completion: @escaping (Result<DailyDistance, Error>) -> Void) {
        guard HKHealthStore.isHealthDataAvailable(),
              let type = HKQuantityType.quantityType(forIdentifier: .distanceWalkingRunning)
        else { completion(.failure(Failure.unavailable)); return }
        let now = Date()
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: now)
        let predicate = HKQuery.predicateForSamples(withStart: start, end: now, options: .strictStartDate)
        let query = HKStatisticsQuery(quantityType: type, quantitySamplePredicate: predicate, options: .cumulativeSum) { _, result, error in
            if let error = error { completion(.failure(error)); return }
            guard let quantity = result?.sumQuantity() else {
                completion(.failure(Failure.noReadableData)); return
            }
            let km = quantity.doubleValue(for: HKUnit.meterUnit(with: .kilo))
            let parts = calendar.dateComponents([.year, .month, .day], from: now)
            let date = String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
            completion(.success(DailyDistance(date: date, km: km)))
        }
        store.execute(query)
    }
}

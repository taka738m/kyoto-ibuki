import Foundation

// Local-only prototype. Call from the main thread.
final class JourneyLedger {
    struct State: Codable {
        var distances: [String: Double] = ["kyoto": 0, "kiyomizu": 0, "kinkaku": 0, "arashiyama": 0, "gion": 0]
        var dailyTotals: [String: Double] = [:]
    }
    enum LedgerError: Error { case invalidSample, unreadableState }
    private let defaults: UserDefaults
    private let key = "kyotoNativeJourneyLedger.v1"
    let goals: [String: Double] = ["kyoto": 5, "kiyomizu": 3, "kinkaku": 2, "arashiyama": 4, "gion": 3]

    init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    func load() throws -> State {
        guard let data = defaults.data(forKey: key) else { return State() }
        do { return try JSONDecoder().decode(State.self, from: data) }
        catch { throw LedgerError.unreadableState }
    }

    @discardableResult
    func apply(_ sample: WalkingDistance.DailyDistance, destination: String) throws -> Double {
        guard goals[destination] != nil, sample.km.isFinite, sample.km >= 0,
              sample.date.range(of: #"^\d{4}-\d{2}-\d{2}$"#, options: .regularExpression) != nil
        else { throw LedgerError.invalidSample }
        var state = try load()
        let previous = state.dailyTotals[sample.date, default: 0]
        let delta = max(0, sample.km - previous)
        state.dailyTotals[sample.date] = max(previous, sample.km)
        state.distances[destination, default: 0] += delta
        defaults.set(try JSONEncoder().encode(state), forKey: key)
        return delta
    }

    func progress(destination: String) throws -> Double {
        guard let goal = goals[destination] else { throw LedgerError.invalidSample }
        return min(1, max(0, try load().distances[destination, default: 0] / goal))
    }
}

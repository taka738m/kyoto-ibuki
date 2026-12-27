import SwiftUI

// Prototype view: include WalkingDistance.swift in the same iOS target.
// Requires HealthKit entitlement and NSHealthShareUsageDescription.
struct WalkingView: View {
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("walkingAccessRequested") private var requested = false
    @State private var distance: WalkingDistance.DailyDistance?
    @State private var status = "ヘルスケアへの接続許可が必要です。"
    @State private var busy = false
    private let reader = WalkingDistance()

    var body: some View {
        VStack(spacing: 20) {
            Text("京の息吹").font(.largeTitle)
            Text("今日の歩行・走行距離").font(.headline)
            Text(distance.map { String(format: "%.2f km", $0.km) } ?? "— km")
                .font(.system(size: 44, weight: .semibold))
                .accessibilityLabel(distance.map { String(format: "%.2f キロメートル", $0.km) } ?? "距離未取得")
            Text(status).font(.footnote)
            Button("ヘルスケアに接続") { connect() }.disabled(busy)
            Button("距離を更新") { refresh() }.disabled(busy || !requested)
            Text("距離は端末上で読み取ります。旅の進捗への反映は開発中です。")
                .font(.footnote)
        }
        .padding()
        .onAppear { if requested { refresh() } }
        .onChange(of: scenePhase) { phase in
            if phase == .active && requested { refresh() }
        }
    }

    private func connect() {
        guard !busy else { return }
        busy = true
        reader.requestAccess { result in
            DispatchQueue.main.async {
                busy = false
                switch result {
                case .success:
                    requested = true
                    refresh()
                case .failure:
                    status = "接続要求を完了できませんでした。"
                }
            }
        }
    }

    private func refresh() {
        guard !busy else { return }
        busy = true
        distance = nil
        status = "距離を読み取り中…"
        reader.today { result in
            DispatchQueue.main.async {
                busy = false
                switch result {
                case .success(let value):
                    distance = value
                    status = value.date + " の取得距離"
                case .failure:
                    status = "距離を取得できません。ヘルスケアのデータと読み取り許可を確認してください。"
                }
            }
        }
    }
}

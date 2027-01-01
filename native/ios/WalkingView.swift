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
    private let ledger = JourneyLedger()
    @AppStorage("nativeDestination") private var destination = "kyoto"
    @State private var progress: Double = 0
    private let destinations = [("kyoto", "伏見稲荷大社"), ("kiyomizu", "清水寺"), ("kinkaku", "金閣寺"), ("arashiyama", "嵐山"), ("gion", "祇園")]


    var body: some View {
        VStack(spacing: 20) {
            Text("京の息吹").font(.largeTitle)
            Text("今日の歩行・走行距離").font(.headline)
            Text(distance.map { String(format: "%.2f km", $0.km) } ?? "— km")
                .font(.system(size: 44, weight: .semibold))
                .accessibilityLabel(distance.map { String(format: "%.2f キロメートル", $0.km) } ?? "距離未取得")
            Text(status).font(.footnote)
            Picker("旅先", selection: $destination) {
                ForEach(destinations, id: \.0) { item in
                    Text(item.1).tag(item.0)
                }
            }.disabled(busy)
            ProgressView(value: progress)
            Text("旅の達成率 " + String(Int(progress * 100)) + "%")
            Text("新しく取得した距離は選択中の旅先に加算します。")
                .font(.footnote)

            Button("ヘルスケアに接続") { connect() }.disabled(busy)
            Button("距離を更新") { refresh() }.disabled(busy || !requested)
            Text("距離は端末上で読み取ります。旅の進捗も端末内に保存します。")
                .font(.footnote)
        }
        .padding()
        .onAppear { updateProgress(); if requested { refresh() } }
        .onChange(of: destination) { _ in updateProgress() }
        .onChange(of: scenePhase) { phase in
            if phase == .active && requested { refresh() }
        }
    }

    private func updateProgress() {
        do { progress = try ledger.progress(destination: destination) }
        catch { progress = 0; status = "旅の記録を読み込めませんでした。" }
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
        let target = destination
        distance = nil
        status = "距離を読み取り中…"
        reader.today { result in
            DispatchQueue.main.async {
                busy = false
                switch result {
                case .success(let value):
                    distance = value
                    do {
                        let added = try ledger.apply(value, destination: target)
                        progress = try ledger.progress(destination: destination)
                        status = String(format: "新たに %.2f km を旅に反映しました。", added)
                    } catch {
                        status = "距離は取得しましたが、旅の記録を保存できませんでした。"
                    }
                case .failure:
                    status = "距離を取得できません。ヘルスケアのデータと読み取り許可を確認してください。"
                }
            }
        }
    }
}

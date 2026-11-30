import SwiftUI

@main
struct RvciOSApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct ContentView: View {
    @State private var status = "モデル未読込"
    @State private var isRunning = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Image(systemName: "waveform")
                    .font(.system(size: 48))
                Text("RvciOS")
                    .font(.largeTitle.bold())
                Text(status)
                    .foregroundStyle(.secondary)

                Button(isRunning ? "停止" : "オーディオ準備") {
                    isRunning.toggle()
                    status = isRunning ? "オーディオ層は未接続" : "待機中"
                }
                .buttonStyle(.borderedProminent)

                Text("Core MLモデル変換・実機推論は次の実装段階")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding()
            .navigationTitle("RvciOS")
        }
    }
}

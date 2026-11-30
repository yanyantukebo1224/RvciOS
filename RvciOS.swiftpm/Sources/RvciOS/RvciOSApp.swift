import SwiftUI
import UniformTypeIdentifiers

@main
struct RvciOSApp: App {
    var body: some Scene {
        WindowGroup {
            MainView()
        }
    }
}

struct MainView: View {
    @StateObject private var audio = AudioCapture()
    @StateObject private var models = SeedVCModelStore()
    @State private var showingReferencePicker = false
    @State private var showingSourcePicker = false
    @State private var referenceURL: URL?
    @State private var sourceURL: URL?

    var body: some View {
        NavigationStack {
            List {
                Section("モデル") {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Seed-VC V1")
                                .font(.headline)
                            Text(models.summary)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("確認") {
                            Task { await models.loadAvailableModels() }
                        }
                        .buttonStyle(.bordered)
                    }

                    ForEach(SeedVCComponent.allCases) { component in
                        HStack {
                            Text(component.displayName)
                            Spacer()
                            Text(models.status(for: component))
                                .font(.caption)
                                .foregroundStyle(models.isAvailable(component) ? .green : .secondary)
                        }
                    }
                }

                Section("参照音声（変換先の声）") {
                    if let referenceURL {
                        Label(referenceURL.lastPathComponent, systemImage: "waveform")
                            .lineLimit(1)
                    } else {
                        Text("参照音声は未選択")
                            .foregroundStyle(.secondary)
                    }
                    Button("参照音声を読み込む") {
                        showingReferencePicker = true
                    }
                }

                Section("変換元音声") {
                    if let sourceURL {
                        Label(sourceURL.lastPathComponent, systemImage: "waveform")
                            .lineLimit(1)
                    } else if let url = audio.lastRecordingURL {
                        Label(url.lastPathComponent, systemImage: "mic")
                            .lineLimit(1)
                    } else {
                        Text("音声ファイルを選ぶか、下で録音")
                            .foregroundStyle(.secondary)
                    }
                    Button("音声ファイルを読み込む") {
                        showingSourcePicker = true
                    }
                }

                Section("マイク録音") {
                    HStack {
                        Image(systemName: audio.isRecording ? "record.circle.fill" : "mic")
                            .foregroundStyle(audio.isRecording ? .red : .primary)
                        Text(audio.isRecording ? "録音中" : "待機中")
                        Spacer()
                        Button(audio.isRecording ? "録音停止" : "録音開始") {
                            if audio.isRecording {
                                audio.stopRecording()
                            } else {
                                Task { await audio.startRecording() }
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(audio.isRecording ? .red : .indigo)
                    }
                    if let message = audio.errorMessage {
                        Text(message)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }

                Section {
                    Label("変換エンジンはCore MLモデルの移植後に接続します", systemImage: "hammer")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Text("現段階では音声の読み込み・録音とモデル検出まで動作します。変換できるように見せかける仮ボタンは置いていません。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("RvciOS")
            .task {
                await models.loadAvailableModels()
            }
            .fileImporter(
                isPresented: $showingReferencePicker,
                allowedContentTypes: [.audio],
                allowsMultipleSelection: false
            ) { result in
                importAudio(result, isReference: true)
            }
            .fileImporter(
                isPresented: $showingSourcePicker,
                allowedContentTypes: [.audio],
                allowsMultipleSelection: false
            ) { result in
                importAudio(result, isReference: false)
            }
        }
    }

    private func importAudio(_ result: Result<[URL], Error>, isReference: Bool) {
        do {
            guard let pickedURL = try result.get().first else { return }
            let didAccess = pickedURL.startAccessingSecurityScopedResource()
            defer {
                if didAccess { pickedURL.stopAccessingSecurityScopedResource() }
            }

            let destination = FileManager.default.urls(
                for: .documentDirectory,
                in: .userDomainMask
            )[0].appendingPathComponent(
                "\(isReference ? "Reference" : "Source")_\(UUID().uuidString)_\(pickedURL.lastPathComponent)"
            )
            try FileManager.default.copyItem(at: pickedURL, to: destination)

            if isReference {
                referenceURL = destination
            } else {
                sourceURL = destination
            }
            audio.errorMessage = nil
        } catch {
            audio.errorMessage = "音声ファイルを読み込めませんでした: \(error.localizedDescription)"
        }
    }
}

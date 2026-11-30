import CoreML
import Foundation
import Combine

enum SeedVCComponent: String, CaseIterable, Identifiable {
    case whisperEncoder = "WhisperEncoder"
    case campplus = "CAMPPlus"
    case dit = "SeedVCDiT"
    case bigvgan = "BigVGAN"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .whisperEncoder: return "Whisper-small Encoder"
        case .campplus: return "CAMPPlus Style Encoder"
        case .dit: return "Seed-VC DiT / CFM"
        case .bigvgan: return "BigVGAN v2"
        }
    }
}

@MainActor
final class SeedVCModelStore: ObservableObject {
    @Published private(set) var loaded: Set<SeedVCComponent> = []
    @Published private(set) var failures: [SeedVCComponent: String] = [:]

    private var models: [SeedVCComponent: MLModel] = [:]

    var summary: String {
        "\(loaded.count)/\(SeedVCComponent.allCases.count) モデル読込済み"
    }

    func isAvailable(_ component: SeedVCComponent) -> Bool {
        loaded.contains(component)
    }

    func status(for component: SeedVCComponent) -> String {
        if loaded.contains(component) { return "読込済み" }
        if let failure = failures[component] { return failure }
        return "未配置"
    }

    func loadAvailableModels() async {
        for component in SeedVCComponent.allCases where models[component] == nil {
            guard let url = Bundle.module.url(
                forResource: component.rawValue,
                withExtension: "mlmodelc"
            ) else {
                continue
            }

            do {
                let configuration = MLModelConfiguration()
                configuration.computeUnits = .all
                let model = try await MLModel.load(
                    contentsOf: url,
                    configuration: configuration
                )
                models[component] = model
                loaded.insert(component)
                failures[component] = nil
            } catch {
                failures[component] = "読込失敗"
            }
        }
    }
}

// swift-tools-version: 5.9
import PackageDescription
import AppleProductTypes

let package = Package(
    name: "RvciOS",
    platforms: [.iOS("17.0")],
    products: [
        .iOSApplication(
            name: "RvciOS",
            targets: ["RvciOS"],
            bundleIdentifier: "jp.yanyantukebo1224.RvciOS",
            teamIdentifier: "",
            displayVersion: "0.1.0",
            bundleVersion: "1",
            appIcon: .placeholder,
            accentColor: .presetColor(.indigo),
            supportedDeviceFamilies: [.pad, .phone],
            supportedInterfaceOrientations: [.portrait, .landscapeLeft, .landscapeRight],
            capabilities: [],
            additionalInfoPlistContentFilePath: "Info.plist"
        )
    ],
    targets: [
        .executableTarget(
            name: "RvciOS",
            path: "Sources/RvciOS",
            resources: [.process("Resources")]
        )
    ]
)

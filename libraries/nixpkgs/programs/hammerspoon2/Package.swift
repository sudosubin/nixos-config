// swift-tools-version: 6.2
import PackageDescription

// SWIFT_DEFAULT_ACTOR_ISOLATION, SWIFT_APPROACHABLE_CONCURRENCY, SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY
let concurrency: [SwiftSetting] = [
  .defaultIsolation(MainActor.self),
  .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
  .enableUpcomingFeature("InferIsolatedConformances"),
  .enableUpcomingFeature("InferSendableFromCaptures"),
  .enableUpcomingFeature("DisableOutwardActorInference"),
  .enableUpcomingFeature("GlobalActorIsolatedTypesUsability"),
  .enableUpcomingFeature("MemberImportVisibility"),
]

let package = Package(
  name: "Hammerspoon 2",
  platforms: [.macOS(.v26)],
  dependencies: [
    .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.8.0"),
    .package(url: "https://github.com/Hammerspoon/AXSwift", branch: "main"),
    .package(url: "https://github.com/Hammerspoon/javascript-core-extras", branch: "main"),
    .package(url: "https://github.com/Hammerspoon/swift-commandlinekit", branch: "master"),
    .package(url: "https://github.com/Hammerspoon/swift-mqtt", branch: "main"),
  ],
  targets: [
    // Named HSScreenPrivate, SwiftPM would make HSScreenPrivate.h the only header in its module
    .target(
      name: "HSScreenObjC",
      path: "Hammerspoon 2/Modules/hs.screen",
      sources: ["HSScreenPrivate.m"],
      publicHeadersPath: "."
    ),
    .target(
      name: "HSWindowObjC",
      path: "Hammerspoon 2/Modules/hs.window",
      sources: ["HSWindowPrivate.m"],
      publicHeadersPath: "."
    ),
    .target(
      name: "HALPropertyListenerObjC",
      path: "Hammerspoon 2/Engine",
      sources: ["HALPropertyListener.m"],
      publicHeadersPath: ".",
      cSettings: [.unsafeFlags(["-fobjc-arc"])],
      linkerSettings: [
        .linkedFramework("CoreAudio"),
        .linkedFramework("CoreMediaIO"),
      ]
    ),
    .executableTarget(
      name: "Hammerspoon 2",
      dependencies: [
        "HSScreenObjC",
        "HSWindowObjC",
        "HALPropertyListenerObjC",
        .product(name: "Sparkle", package: "Sparkle"),
        .product(name: "AXSwift", package: "AXSwift"),
        .product(name: "JavaScriptCoreExtras", package: "javascript-core-extras"),
        .product(name: "MQTT", package: "swift-mqtt"),
      ],
      path: "Hammerspoon 2",
      exclude: [
        "AppIcon.icon",
        "Assets.xcassets",
        "Bridging-Header.h",
        "Engine/HALPropertyListener.h",
        "Engine/HALPropertyListener.m",
        "Modules/hs.midi_/README_FOLDER_NAME.md",
        "Modules/hs.screen/HSScreenPrivate.h",
        "Modules/hs.screen/HSScreenPrivate.m",
        "Modules/hs.window/HSWindowPrivate.h",
        "Modules/hs.window/HSWindowPrivate.m",
      ],
      swiftSettings: concurrency + [
        .swiftLanguageMode(.v6),
        .strictMemorySafety(),
        .unsafeFlags([
          // SWIFT_OBJC_BRIDGING_HEADER
          "-import-objc-header", "Hammerspoon 2/Bridging-Header.h",
          // `import AVKit` implies _AVKit_SwiftUI (VideoPlayer) in Xcode
          "-Xfrontend", "-enable-cross-import-overlays",
        ]),
      ],
      linkerSettings: [
        .linkedFramework("AVKit"),
        .linkedFramework("ScriptingBridge"),
        .linkedLibrary("sqlite3"),
      ]
    ),
    .executableTarget(
      name: "HammerspoonOSAScriptHelper",
      path: "HammerspoonOSAScriptHelper",
      exclude: ["Info.plist"],
      swiftSettings: concurrency + [
        .swiftLanguageMode(.v5),
        .enableExperimentalFeature("StrictConcurrency=complete"),
      ]
    ),
    .executableTarget(
      name: "hs2",
      dependencies: [
        .product(name: "CommandLineKit", package: "swift-commandlinekit"),
      ],
      path: "hs2",
      swiftSettings: concurrency + [
        .swiftLanguageMode(.v6),
        .strictMemorySafety(),
      ]
    ),
    .executableTarget(
      name: "HammerspoonIPCBroker",
      path: "HammerspoonIPCBroker",
      swiftSettings: concurrency + [
        .swiftLanguageMode(.v6),
        .strictMemorySafety(),
      ]
    ),
  ]
)

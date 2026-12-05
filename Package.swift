// swift-tools-version: 6.2
import PackageDescription

// gaea-plugin-sensenova: SenseTime's SenseNova-U1.5 and U1.6 8B MoT (Apache-2.0) as a Gaea research plugin. One worker
// executable built on GaeaPluginKit over sensenova-u1-swift, packaged as a signed .gaeaplugin by scripts/build-plugin.sh.
//
// sensenova-inproc is not part of the plugin: it runs the same package in-process through MLXServeEngine, with the same
// dependency resolution, as the reference a run through Gaea is compared against.
//
// GAEA_PLUGIN_KIT_PATH points the kit at a local checkout while you work on both.
let kitPath = Context.environment["GAEA_PLUGIN_KIT_PATH"]

let package = Package(
    name: "gaea-plugin-sensenova",
    platforms: [.macOS(.v26)], // mlx-engine-swift's MLXToolKit requires macOS 26
    dependencies: [
        kitPath.map { .package(path: $0) }
            ?? .package(url: "https://github.com/xocialize-code/gaea-plugin-kit.git", from: "0.14.1"), // 0.14.1 on: the manifest names the engine actually linked (MLXEngineRelease)
        // 0.8.0 adds the SenseNova-U1.6 distill tiers beside the U1.5 ones and changes none of them (Gaea AB-A-0362).
        .package(url: "https://github.com/xocialize/sensenova-u1-swift.git", exact: "0.8.0"),
        // mlx-engine-swift 0.83.0, the fleet's stack (contract 1.67.0, which Gaea 1.10.0 decodes). Pinned exactly: a later
        // 0.x could add fields to the worker's memory report that GPP v1's closed schema doesn't carry, or a contract Gaea
        // can't decode, and 0.85.0 announces GPU work from inside a worker, not yet checked in a plugin.
        .package(url: "https://github.com/xocialize/mlx-engine-swift.git", exact: "0.83.0"),
        // The fleet's mlx-swift fork (AB-D-0264): upstream 0.33.x with the vendored MLX's head-dim-split SDPA routes off,
        // which abort or give wrong attention on M5 (AB-R-1009). A root line naming ml-explore's URL would win and drop
        // the patch.
        .package(url: "https://github.com/xocialize/mlx-swift", from: "0.33.1"),
    ],
    targets: [
        .target(
            name: "SenseNovaPlugin",
            dependencies: [
                .product(name: "GaeaPluginKit", package: "gaea-plugin-kit"),
                .product(name: "MLXSenseNovaU1", package: "sensenova-u1-swift"),
                .product(name: "MLXToolKit", package: "mlx-engine-swift"),
            ]
        ),
        .executableTarget(
            name: "gaea-sensenova-worker",
            dependencies: [
                "SenseNovaPlugin",
                .product(name: "GaeaPluginKit", package: "gaea-plugin-kit"),
            ]
        ),
        .executableTarget(
            name: "sensenova-inproc",
            dependencies: [
                "SenseNovaPlugin",
                .product(name: "MLXSenseNovaU1", package: "sensenova-u1-swift"),
                .product(name: "MLXToolKit", package: "mlx-engine-swift"),
                .product(name: "MLXServeCore", package: "mlx-engine-swift"),
            ],
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .testTarget(
            name: "SenseNovaPluginTests",
            dependencies: ["SenseNovaPlugin", .product(name: "GaeaPluginKit", package: "gaea-plugin-kit"),
                           .product(name: "GaeaProtocol", package: "gaea-plugin-kit"), .product(name: "MLXToolKit", package: "mlx-engine-swift")]
        ),
    ]
)

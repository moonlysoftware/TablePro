// swift-tools-version: 6.0
// Moonly's build of a TablePro subset (AGPL-3.0, see LICENSE and moonly/MOONLY.md): the PostgreSQL, MySQL and
// Redis drivers and what they need, plus the SQL editor (SQL and JSON grammars only), compiled straight from
// upstream's apple/ folders. Run moonly/fetch-libs.sh first; it puts the static C libraries in apple/Libs.
import PackageDescription

// TablePro compiles this code under approachable concurrency and MemberImportVisibility.
let settings: [SwiftSetting] = [
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances"),
    .enableUpcomingFeature("MemberImportVisibility"),
]
let libs = Context.packageDirectory + "/apple/Libs"
let core = "apple/Packages/TableProCore/Sources/"
let editor = "apple/Packages/TableProEditor/Sources/"
let grammars = "apple/Packages/TableProGrammars/Sources/"
let plugins = "apple/Plugins/"
// The Plugins/Shared files the DriverPlugin template in project.yml compiles into each driver.
let unusedShared = ["MoonlyShared/PluginExportOutputBuffer.swift", "MoonlyShared/PluginExportSpelling.swift", "MoonlyShared/PluginHexText.swift"]

func coreTarget(_ name: String, _ deps: [Target.Dependency] = []) -> Target {
    .target(name: name, dependencies: deps, path: core + name, swiftSettings: settings)
}

let package = Package(
    name: "TablePro",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "TableProDrivers", targets: ["PostgreSQLDriver", "MySQLDriver", "RedisDriver", "TableProPluginKit"]),
        .library(name: "TableProEditorKit", targets: ["TableProEditorKit"]),
    ],
    // Pinned to the versions TablePro resolves (its Package.resolved files).
    dependencies: [
        // 0.25.0, by commit: upstream moved to tree-sitter/swift-tree-sitter and removed that tag.
        .package(url: "https://github.com/ChimeHQ/SwiftTreeSitter.git", revision: "08ef81eb8620617b55b08868126707ad72bf754f"),
        .package(url: "https://github.com/ChimeHQ/TextStory", exact: "0.9.2"),
        .package(url: "https://github.com/ChimeHQ/TextFormation", exact: "0.9.0"),
        .package(url: "https://github.com/apple/swift-collections.git", exact: "1.6.0"),
    ],
    targets: [
        coreTarget("TableProLogRedaction"),
        coreTarget("TableProCoreTypes"),
        coreTarget("TableProGeometry"),
        coreTarget("TableProSQLQuoting"),
        coreTarget("TableProTLSClientIdentity"),
        coreTarget("TableProSQLVocabulary"),
        .target(name: "TableProPluginKit", path: plugins + "TableProPluginKit", exclude: [".swiftlint.yml"], swiftSettings: settings),
        coreTarget("TableProKerberos", ["TableProCoreTypes"]),
        coreTarget("TableProSQLGrammar", ["TableProSQLQuoting"]),
        coreTarget("TableProMySQLCore", ["TableProGeometry", "TableProSQLQuoting"]),
        coreTarget("TableProPostgreSQLCore", ["TableProSQLQuoting"]),
        coreTarget("TableProRedisCore"),
        .target(name: "CLibPQ", path: plugins + "PostgreSQLDriverPlugin/CLibPQ", publicHeadersPath: "."),
        .target(name: "CMariaDB", path: plugins + "MySQLDriverPlugin/CMariaDB", publicHeadersPath: "."),
        .target(name: "CRedis", path: plugins + "RedisDriverPlugin/CRedis", publicHeadersPath: "."),
        .target(
            name: "PostgreSQLDriver",
            dependencies: [
                "CLibPQ", "TableProPluginKit", "TableProCoreTypes", "TableProGeometry", "TableProKerberos",
                "TableProLogRedaction", "TableProPostgreSQLCore", "TableProSQLGrammar", "TableProSQLQuoting",
                "TableProSQLVocabulary", "TableProTLSClientIdentity",
            ],
            path: plugins + "PostgreSQLDriverPlugin",
            exclude: ["CLibPQ", "Info.plist"] + unusedShared,
            swiftSettings: settings,
            linkerSettings: [
                .unsafeFlags(["-L" + libs, "-Xlinker", "-force_load", "-Xlinker", libs + "/libpq.a", libs + "/libpgcommon.a", libs + "/libpgport.a"]),
                .linkedLibrary("ssl"), .linkedLibrary("crypto"), .linkedLibrary("z"), .linkedFramework("GSS"),
            ]
        ),
        .target(
            name: "MySQLDriver",
            dependencies: [
                "CMariaDB", "TableProPluginKit", "TableProCoreTypes", "TableProGeometry", "TableProKerberos",
                "TableProLogRedaction", "TableProMySQLCore", "TableProSQLGrammar", "TableProSQLQuoting", "TableProSQLVocabulary",
            ],
            path: plugins + "MySQLDriverPlugin",
            exclude: ["CMariaDB", "Info.plist"] + unusedShared,
            swiftSettings: settings,
            linkerSettings: [
                // CMariaDB's module map links "mariadb"; force_load keeps its statically registered auth plugins.
                .unsafeFlags(["-L" + libs, "-Xlinker", "-force_load", "-Xlinker", libs + "/libmariadb.a"]),
                .linkedLibrary("ssl"), .linkedLibrary("crypto"), .linkedLibrary("iconv"), .linkedLibrary("z"),
                .linkedFramework("GSS"),
            ]
        ),
        .target(
            name: "RedisDriver",
            dependencies: ["CRedis", "TableProPluginKit", "TableProRedisCore"],
            path: plugins + "RedisDriverPlugin",
            exclude: ["CRedis", "Info.plist"] + unusedShared,
            swiftSettings: settings,
            linkerSettings: [
                .unsafeFlags(["-L" + libs, "-Xlinker", "-force_load", "-Xlinker", libs + "/libhiredis.a",
                              "-Xlinker", "-force_load", "-Xlinker", libs + "/libhiredis_ssl.a"]),
                .linkedLibrary("ssl"), .linkedLibrary("crypto"),
            ]
        ),
        .target(
            name: "TreeSitterGrammars",
            path: grammars + "TreeSitterGrammars",
            exclude: ["ORIGIN.md", "bash", "javascript"],
            publicHeadersPath: "include",
            cSettings: [.headerSearchPath("vendored-headers")]
        ),
        .target(
            name: "TableProGrammars",
            dependencies: ["TreeSitterGrammars", .product(name: "SwiftTreeSitter", package: "SwiftTreeSitter")],
            path: grammars + "TableProGrammars",
            exclude: ["Queries"]
        ),
        .target(name: "TableProTextEngineObjC", path: editor + "TableProTextEngineObjC", publicHeadersPath: "include", swiftSettings: [.swiftLanguageMode(.v5)]),
        .target(
            name: "TableProTextEngine",
            dependencies: ["TableProTextEngineObjC", "TextStory", .product(name: "DequeModule", package: "swift-collections")],
            path: editor + "TableProTextEngine",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .target(
            name: "TableProEditorKit",
            dependencies: ["TableProTextEngine", "TableProGrammars", "TextFormation", .product(name: "_RopeModule", package: "swift-collections")],
            path: editor + "TableProEditorKit",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .executableTarget(name: "LinkCheck", dependencies: ["PostgreSQLDriver", "MySQLDriver", "RedisDriver", "TableProPluginKit", "TableProEditorKit"], path: "moonly/LinkCheck"),
    ]
)

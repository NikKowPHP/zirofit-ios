// swift-tools-version:5.7
import PackageDescription

let package = Package(
    name: "ZiroFit",
    platforms: [
        .iOS(.v16)
    ],
    products: [
        .library(
            name: "ZiroFit",
            targets: ["ZiroFit"]
        ),
    ],
    dependencies: [
        // Supabase
        .package(url: "https://github.com/supabase/supabase-swift.git", from: "2.0.0"),
        // WatermelonDB
        .package(url: "https://github.com/Nozbe/WatermelonDB.git", from: "0.27.0")
    ],
    targets: [
        .target(
            name: "ZiroFit",
            dependencies: [
                .product(name: "Supabase", package: "supabase-swift"),
                .product(name: "WatermelonDB", package: "WatermelonDB")
            ]
        )
    ]
)

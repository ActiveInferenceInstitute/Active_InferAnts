// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "ActiveInferenceSwift",
    targets: [
        .executableTarget(
            name: "ActiveInferenceSwift",
            path: ".",
            exclude: ["AGENTS.md", "README.md", "SKILL.md", "SPEC.md", "run.sh"],
            sources: ["ActiveInferenceAgent.swift"]
        )
    ]
)

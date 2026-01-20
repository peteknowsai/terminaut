import Foundation

/// Service to generate 80s arcade-style graphics for projects using NanoBanana CLI
class GraphicGenerator {
    static let shared = GraphicGenerator()

    private let nanobananaBin = "/Users/pete/Projects/mr-tools/bin/nanobanana"
    private let graphicsDir: URL

    private init() {
        let home = FileManager.default.homeDirectoryForCurrentUser
        graphicsDir = home.appendingPathComponent(".terminaut/graphics")

        // Create graphics directory if needed
        try? FileManager.default.createDirectory(at: graphicsDir, withIntermediateDirectories: true)
    }

    /// Generate an 80s arcade-style graphic for a project
    /// - Parameters:
    ///   - projectName: The name of the project
    ///   - projectPath: The path to the project directory
    /// - Returns: The path to the generated PNG file, or nil if generation failed
    func generateGraphic(projectName: String, projectPath: String) async -> String? {
        let slug = projectName.lowercased()
            .replacingOccurrences(of: " ", with: "-")
            .replacingOccurrences(of: "/", with: "-")

        let outputPath = graphicsDir.appendingPathComponent("\(slug).png")

        // Check if graphic already exists
        if FileManager.default.fileExists(atPath: outputPath.path) {
            return outputPath.path
        }

        // Read README for project description
        let description = readProjectDescription(at: projectPath)

        // Build prompt for arcade-style art
        let prompt = buildPrompt(name: projectName, description: description)

        print("[GraphicGenerator] Generating graphic for \(projectName): \(prompt)")

        // Call nanobanana CLI
        let result = await runNanoBanana(prompt: prompt, outputName: slug)

        if result, FileManager.default.fileExists(atPath: outputPath.path) {
            print("[GraphicGenerator] Generated graphic at \(outputPath.path)")
            return outputPath.path
        } else {
            print("[GraphicGenerator] Failed to generate graphic for \(projectName)")
            return nil
        }
    }

    /// Check if a graphic exists for a project
    func graphicPath(for projectName: String) -> String? {
        let slug = projectName.lowercased()
            .replacingOccurrences(of: " ", with: "-")
            .replacingOccurrences(of: "/", with: "-")

        let path = graphicsDir.appendingPathComponent("\(slug).png")

        if FileManager.default.fileExists(atPath: path.path) {
            return path.path
        }
        return nil
    }

    // MARK: - Private

    private func readProjectDescription(at path: String) -> String? {
        let readmePaths = [
            "README.md",
            "readme.md",
            "README.txt",
            "README"
        ]

        for readmeName in readmePaths {
            let readmePath = (path as NSString).appendingPathComponent(readmeName)
            if let content = try? String(contentsOfFile: readmePath, encoding: .utf8) {
                // Get first paragraph or first 200 chars
                let lines = content.components(separatedBy: .newlines)
                    .filter { !$0.hasPrefix("#") && !$0.isEmpty }
                    .prefix(3)
                    .joined(separator: " ")

                if !lines.isEmpty {
                    // Truncate to 150 chars max
                    let truncated = String(lines.prefix(150))
                    return truncated
                }
            }
        }

        return nil
    }

    private func buildPrompt(name: String, description: String?) -> String {
        var prompt = "80s arcade cabinet side art, retro pixel art style, neon colors on black, for a software project called '\(name)'"

        if let desc = description {
            prompt += ". The project is about: \(desc)"
        }

        prompt += ". Style: synthwave, cyberpunk, arcade game aesthetic, glowing effects"

        return prompt
    }

    private func runNanoBanana(prompt: String, outputName: String) async -> Bool {
        return await withCheckedContinuation { continuation in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: nanobananaBin)
            process.arguments = [
                "--json",
                "-d", graphicsDir.path,
                "-o", outputName,
                prompt
            ]

            // Capture output for debugging
            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = pipe

            do {
                try process.run()
                process.waitUntilExit()

                let success = process.terminationStatus == 0
                if !success {
                    let data = pipe.fileHandleForReading.readDataToEndOfFile()
                    if let output = String(data: data, encoding: .utf8) {
                        print("[GraphicGenerator] NanoBanana error: \(output)")
                    }
                }
                continuation.resume(returning: success)
            } catch {
                print("[GraphicGenerator] Failed to run nanobanana: \(error)")
                continuation.resume(returning: false)
            }
        }
    }
}

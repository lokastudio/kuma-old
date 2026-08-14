import Foundation

struct KubernetesParserService {
    /// Extracts contexts from a raw Kubeconfig YAML content.
    static func parseContexts(from yamlContent: String) -> [String] {
        var contexts: [String] = []
        let lines = yamlContent.components(separatedBy: .newlines)
        
        var inContextsSection = false
        var indentLevel = 0
        
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty || trimmed.hasPrefix("#") { continue }
            
            // Calculate current line indentation
            let currentIndent = line.prefix(while: { $0 == " " || $0 == "\t" }).count
            
            if trimmed.hasPrefix("contexts:") {
                inContextsSection = true
                indentLevel = currentIndent
                continue
            }
            
            if inContextsSection {
                // If we hit another root key with the same or less indentation, we exited contexts
                if currentIndent <= indentLevel && !trimmed.hasPrefix("-") && !trimmed.hasPrefix("contexts:") {
                    inContextsSection = false
                    continue
                }
                
                // Look for - name: or name: under contexts
                if trimmed.hasPrefix("- name:") {
                    let nameVal = trimmed.replacingOccurrences(of: "- name:", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
                    if !nameVal.isEmpty {
                        contexts.append(cleanYamlValue(nameVal))
                    }
                } else if trimmed.hasPrefix("name:") {
                    let nameVal = trimmed.replacingOccurrences(of: "name:", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
                    if !nameVal.isEmpty {
                        contexts.append(cleanYamlValue(nameVal))
                    }
                }
            }
        }
        
        return contexts.sorted()
    }
    
    private static func cleanYamlValue(_ val: String) -> String {
        var clean = val
        if clean.hasPrefix("\"") && clean.hasSuffix("\"") {
            clean = String(clean.dropFirst().dropLast())
        } else if clean.hasPrefix("'") && clean.hasSuffix("'") {
            clean = String(clean.dropFirst().dropLast())
        }
        return clean
    }
    
    /// Tests connectivity of a Kubeconfig by running `kubectl api-versions`
    static func testConnection(kubeConfigID: UUID, context: String?) async -> Bool {
        guard let config = try? await KubeConfigRepository().fetch(id: kubeConfigID) else {
            return false
        }
        
        let tempDir = NSTemporaryDirectory()
        let tempFileUrl = URL(fileURLWithPath: tempDir).appendingPathComponent("kubeconfig-\(kubeConfigID.uuidString)")
        
        do {
            try config.configContent.write(to: tempFileUrl, atomically: true, encoding: .utf8)
        } catch {
            return false
        }
        
        defer {
            try? FileManager.default.removeItem(at: tempFileUrl)
        }
        
        let executablePath = KubectlService.resolvedEnvironment.kubectlPath ?? "/usr/bin/kubectl"
        
        var arguments = ["--kubeconfig", tempFileUrl.path, "api-versions", "--request-timeout=5s"]
        if let ctx = context, !ctx.isEmpty {
            arguments.append(contentsOf: ["--context", ctx])
        }
        
        let (code, _, _) = await ProcessRunner.run(
            executablePath: executablePath,
            arguments: arguments
        )
        return code == 0
    }
}

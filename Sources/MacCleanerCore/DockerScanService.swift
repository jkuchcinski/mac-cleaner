import Foundation

public enum DockerScanService: Sendable {
    /// Parsuje rozmiar z `docker images` (np. `1.2GB`, `500MB`).
    public static func parseHumanSize(_ raw: String) -> Int64 {
        let s = raw.trimmingCharacters(in: .whitespaces).uppercased()
        guard !s.isEmpty else { return 0 }
        let units: [(suffix: String, mult: Int64)] = [
            ("TB", 1_099_511_627_776),
            ("GB", 1_073_741_824),
            ("MB", 1_048_576),
            ("KB", 1024),
            ("B", 1),
        ]
        for u in units {
            if s.hasSuffix(u.suffix) {
                let numStr = String(s.dropLast(u.suffix.count)).trimmingCharacters(in: .whitespaces)
                let normalized = numStr.replacingOccurrences(of: ",", with: ".")
                guard let v = Double(normalized) else { return 0 }
                return Int64(v * Double(u.mult))
            }
        }
        if let v = Double(s.replacingOccurrences(of: ",", with: ".")) {
            return Int64(v)
        }
        return 0
    }

    private static func normalizeImageID(_ s: String) -> String {
        let t = s.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if t.hasPrefix("sha256:") { return t }
        if t.count == 64, t.allSatisfy({ $0.isHexDigit }) { return "sha256:" + t }
        return t
    }

    /// Zwraca zestaw ID obrazów (sha256:…), do których odnosi się co najmniej jeden kontener.
    private static func collectUsedImageIDs() throws -> Set<String> {
        let listOut = try DockerCLI.run(arguments: ["container", "ls", "-aq"])
        let ids = listOut.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        var used = Set<String>()
        for cid in ids {
            let imgRef: String
            do {
                imgRef = try DockerCLI.run(arguments: ["inspect", "-f", "{{.Image}}", String(cid)])
                    .trimmingCharacters(in: .whitespacesAndNewlines)
            } catch {
                continue
            }
            guard !imgRef.isEmpty else { continue }
            let resolved: String
            do {
                resolved = try DockerCLI.run(arguments: ["image", "inspect", "-f", "{{.Id}}", imgRef])
                    .trimmingCharacters(in: .whitespacesAndNewlines)
            } catch {
                used.insert(normalizeImageID(imgRef))
                continue
            }
            used.insert(normalizeImageID(resolved))
        }
        return used
    }

    /// Obrazy bez żadnego kontenera wskazującego na ich ID (w tym wiszące warstwy `<none>`).
    public static func scanUnusedImages() throws -> [DockerImageCandidate] {
        try DockerCLI.checkServer()
        let usedIDs = try collectUsedImageIDs()

        let fmt = "{{.ID}}|{{.Repository}}|{{.Tag}}|{{.Size}}"
        let imgOut = try DockerCLI.run(arguments: ["images", "--no-trunc", "--format", fmt])
        var candidates: [DockerImageCandidate] = []

        for line in imgOut.split(separator: "\n", omittingEmptySubsequences: false) {
            let row = String(line).trimmingCharacters(in: .whitespacesAndNewlines)
            if row.isEmpty { continue }
            let parts = row.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
            guard parts.count >= 4 else { continue }

            let idRaw = parts[0].trimmingCharacters(in: .whitespaces)
            let repo = parts[1].trimmingCharacters(in: .whitespaces)
            let tag = parts[2].trimmingCharacters(in: .whitespaces)
            let sizeStr = parts[3].trimmingCharacters(in: .whitespaces)

            let nid = normalizeImageID(idRaw)
            guard !nid.isEmpty else { continue }
            if usedIDs.contains(nid) { continue }

            let dangling = (repo == "<none>" || repo.isEmpty) && (tag == "<none>" || tag.isEmpty)
            let risk = dangling ? 2 : 3
            let stableId = "\(nid)|\(repo)|\(tag)"
            let size = parseHumanSize(sizeStr)

            candidates.append(
                DockerImageCandidate(
                    id: stableId,
                    repository: repo.isEmpty ? "<none>" : repo,
                    tag: tag.isEmpty ? "<none>" : tag,
                    imageId: nid,
                    sizeBytes: size,
                    risk: risk,
                    isSelected: true
                )
            )
        }

        return candidates.sorted { $0.sizeBytes > $1.sizeBytes }
    }
}

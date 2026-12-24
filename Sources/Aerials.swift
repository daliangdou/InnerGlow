import Foundation

struct Aerial {
    let id: String
    let name: String
    let englishName: String
    let url: URL
}

enum Aerials {
    static let folder = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(
        "Library/Application Support/com.apple.wallpaper")
    static let videos = folder.appendingPathComponent("aerials/videos")
    static let store = folder.appendingPathComponent("Store")
    static let resources = URL(
        fileURLWithPath:
            "/System/Library/ExtensionKit/Extensions/WallpaperAerialsExtension.appex/Contents/Resources")
    typealias Dictionary = [String: Any]
    static func plist(_ url: URL) -> Dictionary? {
        guard let d = try? Data(contentsOf: url) else { return nil }
        return try? PropertyListSerialization.propertyList(from: d, format: nil) as? Dictionary
    }
    static func selected(on uuid: String) -> String? {
        guard let p = plist(store.appendingPathComponent("Index.plist")) else { return nil }
        let settings = (p["Displays"] as? Dictionary)?[uuid] as? Dictionary
        for section in [settings, p["AllSpacesAndDisplays"] as? Dictionary] {
            guard let s = section else { continue }
            for kind in ["Desktop", "Linked"] {
                guard let wallpaper = s[kind] as? Dictionary,
                    let content = wallpaper["Content"] as? Dictionary,
                    let first = (content["Choices"] as? [Dictionary])?.first,
                    first["Provider"] as? String == "com.apple.wallpaper.choice.aerials",
                    let bytes = first["Configuration"] as? Data,
                    let obj = try? PropertyListSerialization.propertyList(from: bytes, format: nil)
                        as? Dictionary,
                    let id = obj["assetID"] as? String
                else { continue }
                return id
            }
            // A per-display static choice takes priority over a global aerial.
            if s["Desktop"] != nil || s["Linked"] != nil { return nil }
        }
        return nil
    }
    static let labels: [String: (String, String)] = {
        var labels: [String: (String, String)] = [:]
        let file = resources.appendingPathComponent(
            "TVIdleScreenStrings.bundle/Contents/Resources/Localizable.nocache.loctable")
        let table = plist(file)
        let english = table?["en"] as? [String: String]
        let chinese = table?["zh_CN"] as? [String: String]
        if let data = try? Data(contentsOf: resources.appendingPathComponent("entries.json")),
            let obj = try? JSONSerialization.jsonObject(with: data) as? Dictionary,
            let assets = obj["assets"] as? [Dictionary]
        {
            for item in assets {
                if let id = item["id"] as? String {
                    let key = item["localizedNameKey"] as? String ?? ""
                    let en =
                        english?[key] ?? item["accessibilityLabel"] as? String ?? "Aerial " + id.prefix(8)
                    labels[id] = (chinese?[key] ?? en, en)
                }
            }
        }
        return labels
    }()
    static func local() -> [Aerial] {
        let urls =
            (try? FileManager.default.contentsOfDirectory(
                at: videos, includingPropertiesForKeys: [.isRegularFileKey, .fileSizeKey],
                options: [.skipsHiddenFiles])) ?? []
        return urls.compactMap { url -> Aerial? in
            let id = url.deletingPathExtension().lastPathComponent
            guard UUID(uuidString: id) != nil, url.pathExtension.lowercased() == "mov",
                let properties = try? url.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey]),
                properties.isRegularFile == true, (properties.fileSize ?? 0) > 1024
            else { return nil }
            return Aerial(
                id: id, name: labels[id]?.0 ?? "航拍 " + id.prefix(8),
                englishName: labels[id]?.1 ?? "Aerial " + id.prefix(8), url: url)
        }.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}

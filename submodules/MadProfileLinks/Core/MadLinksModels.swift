import Foundation

public enum MadLinksDesign: String, Equatable {
    case row
    case list
}

public enum MadLinksCategory: String, Equatable, CaseIterable {
    case social
    case games
    case music
    case work
}

public enum MadLinksAccountLabel: String {
    case handle
    case name
}

public struct MadLinksAccount: Equatable {
    public let id: String
    public let platform: String
    public let handle: String
    public let displayName: String?
    public let url: String?
    public let verified: Bool
    public private(set) var visible: Bool
    public private(set) var position: Int
    public private(set) var label: MadLinksAccountLabel
    public private(set) var icon: String
    public let activitySupported: Bool
    public private(set) var activity: Bool
    public let activityReconnect: Bool

    public init(id: String, platform: String, handle: String, displayName: String?, url: String?, verified: Bool, visible: Bool, position: Int, label: MadLinksAccountLabel = .handle, icon: String = "default", activitySupported: Bool = false, activity: Bool = false, activityReconnect: Bool = false) {
        self.id = id
        self.platform = platform
        self.handle = handle
        self.displayName = displayName
        self.url = url
        self.verified = verified
        self.visible = visible
        self.position = position
        self.label = label
        self.icon = icon
        self.activitySupported = activitySupported
        self.activity = activity
        self.activityReconnect = activityReconnect
    }

    public var usesFavicon: Bool {
        return self.platform == "domain" && self.icon == "favicon"
    }

    public var faviconHost: String? {
        guard self.platform == "domain", let url = self.url, let host = URL(string: url)?.host, !host.isEmpty else {
            return nil
        }
        return host
    }

    public var title: String {
        let name = self.displayName ?? ""
        if self.label == .name, !name.isEmpty {
            return name
        }
        if !self.handle.isEmpty {
            return self.handle
        }
        if !name.isEmpty {
            return name
        }
        return MadLinksPlatformInfo.name(self.platform)
    }

    public var hasLabelChoice: Bool {
        guard let displayName = self.displayName, !displayName.isEmpty, !self.handle.isEmpty else {
            return false
        }
        return displayName != self.handle
    }

    public func withVisible(_ visible: Bool) -> MadLinksAccount {
        var result = self
        result.visible = visible
        return result
    }

    public func withPosition(_ position: Int) -> MadLinksAccount {
        var result = self
        result.position = position
        return result
    }

    public func withIcon(_ icon: String) -> MadLinksAccount {
        var result = self
        result.icon = icon
        return result
    }

    public func withLabel(_ label: MadLinksAccountLabel) -> MadLinksAccount {
        var result = self
        result.label = label
        return result
    }

    public func withActivity(_ activity: Bool) -> MadLinksAccount {
        var result = self
        result.activity = activity
        return result
    }
}

public struct MadLinksActivity: Equatable {
    public struct Timeline: Equatable {
        public let progress: Double
        public let duration: Double
        public let receivedAt: Double

        public init(progress: Double, duration: Double, receivedAt: Double) {
            self.duration = max(0.0, duration)
            self.progress = min(self.duration, max(0.0, progress))
            self.receivedAt = receivedAt
        }

        public func position(at timestamp: Double) -> Double {
            return min(self.duration, self.progress + max(0.0, timestamp - self.receivedAt))
        }

        public static func format(_ seconds: Double) -> String {
            let total = max(0, Int(seconds.rounded(.down)))
            let hours = total / 3600
            let minutes = (total % 3600) / 60
            let rest = total % 60
            if hours > 0 {
                return String(format: "%d:%02d:%02d", hours, minutes, rest)
            }
            return String(format: "%d:%02d", minutes, rest)
        }
    }

    public struct Music: Equatable {
        public let platform: String
        public let title: String
        public let artist: String
        public let album: String?
        public let artwork: String?
        public let url: String?
        public let timeline: Timeline?

        public init(platform: String, title: String, artist: String, album: String?, artwork: String?, url: String?, timeline: Timeline? = nil) {
            self.platform = platform
            self.title = title
            self.artist = artist
            self.album = album
            self.artwork = artwork
            self.url = url
            self.timeline = timeline
        }

        public var line: String {
            return self.artist.isEmpty ? self.title : "\(self.title) — \(self.artist)"
        }
    }

    public struct Game: Equatable {
        public let platform: String
        public let name: String
        public let artwork: String?
        public let url: String?
        public let startedAt: Int64?

        public init(platform: String, name: String, artwork: String?, url: String?, startedAt: Int64?) {
            self.platform = platform
            self.name = name
            self.artwork = artwork
            self.url = url
            self.startedAt = startedAt
        }
    }

    public static let minimumInterval: Double = 5.0
    public static let defaultInterval: Double = 30.0

    public let music: Music?
    public let game: Game?
    public let interval: Double

    public init(music: Music?, game: Game?, interval: Double = MadLinksActivity.defaultInterval) {
        self.music = music
        self.game = game
        self.interval = max(MadLinksActivity.minimumInterval, interval)
    }

    public static let empty = MadLinksActivity(music: nil, game: nil)

    public var isEmpty: Bool {
        return self.music == nil && self.game == nil
    }
}

public struct MadLinksProfile: Equatable {
    public let design: MadLinksDesign
    public let accounts: [MadLinksAccount]
    public let hasActivity: Bool

    public init(design: MadLinksDesign, accounts: [MadLinksAccount], hasActivity: Bool = false) {
        self.design = design
        self.accounts = accounts
        self.hasActivity = hasActivity || accounts.contains(where: { $0.activity })
    }

    public var publicProfile: MadLinksProfile {
        return MadLinksProfile(design: self.design, accounts: self.accounts.filter { $0.visible }, hasActivity: self.hasActivity)
    }
}

public struct MadLinksPlatform: Equatable {
    public let id: String
    public let name: String
    public let category: MadLinksCategory?
    public let method: String
    public let available: Bool
    public let needsClientId: Bool
    public let icon: String?

    public init(id: String, name: String, category: MadLinksCategory?, method: String, available: Bool, needsClientId: Bool = false, icon: String? = nil) {
        self.id = id
        self.name = name
        self.category = category
        self.method = method
        self.available = available
        self.needsClientId = needsClientId
        self.icon = icon
    }
}

public final class MadLinksPlatformRegistry {
    public static let shared = MadLinksPlatformRegistry()

    private let lock = NSLock()
    private var names: [String: String] = [:]
    private var icons: [String: String] = [:]
    private var favicons: [String: String] = [:]

    public init() {
    }

    public func registerFavicon(host: String, url: String?) {
        self.lock.lock()
        defer { self.lock.unlock() }
        if let url, MadLinksPlatformRegistry.isValidIcon(url) {
            self.favicons[host.lowercased()] = url
        }
    }

    public func faviconURL(host: String) -> URL? {
        self.lock.lock()
        defer { self.lock.unlock() }
        return self.favicons[host.lowercased()].flatMap(URL.init(string:))
    }

    public func register(id: String, name: String?, icon: String?) {
        self.lock.lock()
        defer { self.lock.unlock() }
        if let name, !name.isEmpty {
            self.names[id] = name
        }
        if let icon, MadLinksPlatformRegistry.isValidIcon(icon) {
            self.icons[id] = icon
        }
    }

    public func name(_ id: String) -> String? {
        self.lock.lock()
        defer { self.lock.unlock() }
        return self.names[id]
    }

    public func iconURL(_ id: String) -> URL? {
        self.lock.lock()
        defer { self.lock.unlock() }
        return self.icons[id].flatMap(URL.init(string:))
    }

    public static func isValidIcon(_ value: String) -> Bool {
        guard value.count <= 512, let url = URL(string: value), url.scheme?.lowercased() == "https", let host = url.host, !host.isEmpty else {
            return false
        }
        return true
    }
}

public enum MadLinksConnectResult: Equatable {
    case linked(String?)
    case failed(String?)
    case unknown
}

public enum MadLinksPlatformInfo {
    public static let known: [String] = ["steam", "twitch", "spotify", "soundcloud", "lastfm", "github", "gitlab", "discord", "reddit"]

    public static func name(_ platform: String) -> String {
        switch platform {
        case "steam":
            return "Steam"
        case "twitch":
            return "Twitch"
        case "spotify":
            return "Spotify"
        case "soundcloud":
            return "SoundCloud"
        case "lastfm":
            return "Last.fm"
        case "github":
            return "GitHub"
        case "gitlab":
            return "GitLab"
        case "discord":
            return "Discord"
        case "reddit":
            return "Reddit"
        case "domain":
            return (Locale.preferredLanguages.first ?? "").hasPrefix("ru") ? "Домен" : "Domain"
        default:
            if let name = MadLinksPlatformRegistry.shared.name(platform) {
                return name
            }
            return platform.prefix(1).uppercased() + platform.dropFirst()
        }
    }

    public static func category(_ platform: String) -> MadLinksCategory? {
        switch platform {
        case "steam", "twitch":
            return .games
        case "spotify", "soundcloud", "lastfm":
            return .music
        case "github", "gitlab", "domain":
            return .work
        case "discord", "reddit":
            return .social
        default:
            return nil
        }
    }

    public static func iconName(_ platform: String) -> String? {
        guard self.known.contains(platform) else {
            return nil
        }
        return "Mad/Platforms/" + platform
    }

    public static var fallbackCatalog: [MadLinksPlatform] {
        return self.known.map { MadLinksPlatform(id: $0, name: self.name($0), category: self.category($0), method: "login", available: false) }
    }
}

public struct MadLinksDomainClaim: Equatable {
    public let domain: String
    public let displayDomain: String
    public let recordName: String
    public let recordValue: String

    public init(domain: String, displayDomain: String, recordName: String, recordValue: String) {
        self.domain = domain
        self.displayDomain = displayDomain
        self.recordName = recordName
        self.recordValue = recordValue
    }
}

public enum MadLinksParsing {
    public static func domainClaim(from data: Data) -> MadLinksDomainClaim? {
        guard let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any], let domain = object["domain"] as? String, let recordName = object["recordName"] as? String, let recordValue = object["recordValue"] as? String, !domain.isEmpty, recordValue.hasPrefix("mad-verify=") else {
            return nil
        }
        return MadLinksDomainClaim(domain: domain, displayDomain: (object["displayDomain"] as? String) ?? domain, recordName: recordName, recordValue: recordValue)
    }

    public static func initData(fromWebAppUrl string: String) -> String? {
        guard let hashIndex = string.firstIndex(of: "#") else {
            return nil
        }
        let fragment = string[string.index(after: hashIndex)...]
        for pair in fragment.split(separator: "&", omittingEmptySubsequences: true) {
            guard let equalIndex = pair.firstIndex(of: "=") else {
                continue
            }
            let key = pair[pair.startIndex ..< equalIndex]
            guard key == "tgWebAppData" else {
                continue
            }
            let rawValue = String(pair[pair.index(after: equalIndex)...])
            guard let value = rawValue.removingPercentEncoding, !value.isEmpty else {
                return nil
            }
            return value
        }
        return nil
    }

    public static func token(from data: Data) -> String? {
        guard let object = self.jsonObject(data), let token = object["token"] as? String, !token.isEmpty else {
            return nil
        }
        return token
    }

    public static func profile(from data: Data) -> MadLinksProfile? {
        guard let object = self.jsonObject(data) else {
            return nil
        }
        let design = (object["design"] as? String).flatMap(MadLinksDesign.init(rawValue:)) ?? .row
        let hasActivity = self.bool(object["hasActivity"]) ?? false
        guard let rawAccounts = object["accounts"] as? [Any] else {
            return MadLinksProfile(design: design, accounts: [], hasActivity: hasActivity)
        }
        var accounts: [MadLinksAccount] = []
        for (index, item) in rawAccounts.enumerated() {
            guard let item = item as? [String: Any], let account = self.account(item, index: index) else {
                continue
            }
            accounts.append(account)
        }
        let sorted = accounts.enumerated().sorted { lhs, rhs in
            if lhs.element.position != rhs.element.position {
                return lhs.element.position < rhs.element.position
            }
            return lhs.offset < rhs.offset
        }.map { $0.element }
        return MadLinksProfile(design: design, accounts: sorted, hasActivity: hasActivity)
    }

    public static func activity(from data: Data) -> MadLinksActivity? {
        guard let object = self.jsonObject(data) else {
            return nil
        }
        var music: MadLinksActivity.Music?
        for key in ["music", "game"] {
            if let item = object[key] as? [String: Any], let platform = item["platform"] as? String, let icon = item["platformIcon"] as? String, MadLinksPlatformRegistry.isValidIcon(icon) {
                MadLinksPlatformRegistry.shared.register(id: platform, name: nil, icon: icon)
            }
        }
        if let item = object["music"] as? [String: Any], let platform = item["platform"] as? String, let title = item["title"] as? String, !title.isEmpty {
            var timeline: MadLinksActivity.Timeline?
            if let progress = (item["progress"] as? NSNumber)?.doubleValue, let duration = (item["duration"] as? NSNumber)?.doubleValue, duration > 0.0 {
                timeline = MadLinksActivity.Timeline(progress: progress / 1000.0, duration: duration / 1000.0, receivedAt: Date().timeIntervalSince1970)
            }
            music = MadLinksActivity.Music(platform: platform, title: title, artist: (item["artist"] as? String) ?? "", album: (item["album"] as? String).flatMap { $0.isEmpty ? nil : $0 }, artwork: self.httpsUrl(item["artwork"]), url: self.httpsUrl(item["url"]), timeline: timeline)
        }
        var game: MadLinksActivity.Game?
        if let item = object["game"] as? [String: Any], let platform = item["platform"] as? String, let name = item["name"] as? String, !name.isEmpty {
            game = MadLinksActivity.Game(platform: platform, name: name, artwork: self.httpsUrl(item["artwork"]), url: self.httpsUrl(item["url"]), startedAt: (item["startedAt"] as? NSNumber)?.int64Value)
        }
        let interval = (object["ttl"] as? NSNumber)?.doubleValue ?? MadLinksActivity.defaultInterval
        return MadLinksActivity(music: music, game: game, interval: interval)
    }

    static func httpsUrl(_ value: Any?) -> String? {
        guard let value = value as? String, value.lowercased().hasPrefix("https://"), URL(string: value) != nil else {
            return nil
        }
        return value
    }

    public static func platforms(from data: Data) -> [MadLinksPlatform]? {
        guard let parsed = try? JSONSerialization.jsonObject(with: data, options: []) else {
            return nil
        }
        let rawList: [Any]
        if let list = parsed as? [Any] {
            rawList = list
        } else if let object = parsed as? [String: Any], let list = object["platforms"] as? [Any] {
            rawList = list
        } else {
            return nil
        }
        var result: [MadLinksPlatform] = []
        for item in rawList {
            guard let item = item as? [String: Any], let id = item["id"] as? String, !id.isEmpty else {
                continue
            }
            let name = (item["name"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? MadLinksPlatformInfo.name(id)
            let category = (item["category"] as? String).flatMap(MadLinksCategory.init(rawValue:)) ?? MadLinksPlatformInfo.category(id)
            let method = (item["method"] as? String) ?? "login"
            let available = self.bool(item["available"]) ?? false
            let needsClientId = self.bool(item["needsClientId"]) ?? false
            let icon = (item["icon"] as? String).flatMap { MadLinksPlatformRegistry.isValidIcon($0) ? $0 : nil }
            if id != "domain" {
                MadLinksPlatformRegistry.shared.register(id: id, name: item["name"] as? String, icon: icon)
            }
            result.append(MadLinksPlatform(id: id, name: name, category: category, method: method, available: available, needsClientId: needsClientId, icon: icon))
        }
        return result
    }

    public static func connectResult(_ url: URL) -> MadLinksConnectResult {
        guard url.scheme?.lowercased() == "mad", url.host?.lowercased() == "accounts" else {
            return .unknown
        }
        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        let query = components?.queryItems ?? []
        let platform = query.first(where: { $0.name == "platform" })?.value
        switch url.pathComponents.filter({ $0 != "/" }).first?.lowercased() {
        case "linked":
            return .linked(platform)
        case "failed":
            return .failed(query.first(where: { $0.name == "reason" || $0.name == "error" })?.value)
        default:
            return .unknown
        }
    }

    public static func isValidClientId(_ value: String) -> Bool {
        return value.count == 32 && value.allSatisfy { $0.isHexDigit }
    }

    public static func connectStartUrl(base: URL, platform: String, token: String, clientId: String? = nil) -> URL? {
        guard var components = URLComponents(url: base, resolvingAgainstBaseURL: false) else {
            return nil
        }
        var allowed = CharacterSet.urlPathAllowed
        allowed.remove(charactersIn: "/")
        guard let encodedPlatform = platform.addingPercentEncoding(withAllowedCharacters: allowed) else {
            return nil
        }
        components.percentEncodedPath = "/api/v1/connect/\(encodedPlatform)/start"
        var tokenAllowed = CharacterSet.alphanumerics
        tokenAllowed.insert(charactersIn: "-._~")
        guard let encodedToken = token.addingPercentEncoding(withAllowedCharacters: tokenAllowed) else {
            return nil
        }
        var query = "token=" + encodedToken
        if let clientId {
            guard self.isValidClientId(clientId) else {
                return nil
            }
            query += "&client_id=" + clientId
        }
        components.percentEncodedQuery = query
        return components.url
    }

    static func account(_ item: [String: Any], index: Int) -> MadLinksAccount? {
        let id: String
        if let value = item["id"] as? String {
            id = value
        } else if let value = item["id"] as? NSNumber {
            id = value.stringValue
        } else {
            return nil
        }
        guard let platform = item["platform"] as? String, !platform.isEmpty else {
            return nil
        }
        let handle = (item["handle"] as? String) ?? ""
        let displayName = (item["displayName"] as? String) ?? (item["display_name"] as? String)
        var url = item["url"] as? String
        if let value = url, !(value.lowercased().hasPrefix("https://") || value.lowercased().hasPrefix("http://")) {
            url = nil
        }
        let verified = self.bool(item["verified"]) ?? false
        let visible = self.bool(item["visible"]) ?? true
        let position = (item["position"] as? NSNumber)?.intValue ?? index
        let label = (item["label"] as? String).flatMap(MadLinksAccountLabel.init(rawValue:)) ?? .handle
        let icon = (item["icon"] as? String).flatMap { ["default", "favicon"].contains($0) ? $0 : nil } ?? "default"
        if platform != "domain" {
            MadLinksPlatformRegistry.shared.register(id: platform, name: item["platformName"] as? String, icon: item["platformIcon"] as? String)
        } else if let host = url.flatMap(URL.init(string:))?.host, !host.isEmpty {
            MadLinksPlatformRegistry.shared.registerFavicon(host: host, url: item["favicon"] as? String)
        }
        return MadLinksAccount(id: id, platform: platform, handle: handle, displayName: displayName, url: url, verified: verified, visible: visible, position: position, label: label, icon: icon, activitySupported: self.bool(item["activitySupported"]) ?? false, activity: self.bool(item["activity"]) ?? false, activityReconnect: self.bool(item["activityReconnect"]) ?? false)
    }

    public static func account(from data: Data) -> MadLinksAccount? {
        guard let item = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else {
            return nil
        }
        return self.account(item, index: 0)
    }

    public static func needsReconnect(_ data: Data) -> Bool {
        guard let item = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else {
            return false
        }
        return self.bool(item["reconnect"]) ?? false
    }

    static func bool(_ value: Any?) -> Bool? {
        if let value = value as? Bool {
            return value
        }
        if let value = value as? NSNumber {
            return value.intValue != 0
        }
        return nil
    }

    static func jsonObject(_ data: Data) -> [String: Any]? {
        return (try? JSONSerialization.jsonObject(with: data, options: [])) as? [String: Any]
    }
}

import Foundation
import UIKit
import MadProfileLinksCore

public final class MadLinksFavicons {
    public static let shared = MadLinksFavicons()

    private var images: [String: UIImage] = [:]
    private var waiting: [String: [(UIImage?) -> Void]] = [:]
    private var failed: Set<String> = []

    private func render(_ favicon: UIImage) -> UIImage {
        let size = CGSize(width: 60.0, height: 60.0)
        return UIGraphicsImageRenderer(size: size).image { _ in
            UIBezierPath(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: 14.0).addClip()
            favicon.draw(in: CGRect(origin: .zero, size: size))
        }
    }

    public func cached(host: String) -> UIImage? {
        return self.images[host]
    }

    public func load(host: String, completion: @escaping (UIImage?) -> Void) {
        if let image = self.images[host] {
            completion(image)
            return
        }
        if self.failed.contains(host) {
            completion(nil)
            return
        }
        if self.waiting[host] != nil {
            self.waiting[host]?.append(completion)
            return
        }
        self.waiting[host] = [completion]
        var allowed = CharacterSet.urlPathAllowed
        allowed.remove(charactersIn: "/")
        guard let encoded = host.addingPercentEncoding(withAllowedCharacters: allowed), let url = URL(string: "https://icons.duckduckgo.com/ip3/\(encoded).ico") else {
            self.finish(host: host, image: nil)
            return
        }
        var request = URLRequest(url: url)
        request.timeoutInterval = 15.0
        URLSession.shared.dataTask(with: request, completionHandler: { [weak self] data, response, _ in
            var image: UIImage?
            if let data, (response as? HTTPURLResponse)?.statusCode == 200, data.count < 512 * 1024, let favicon = UIImage(data: data) {
                image = self?.render(favicon)
            }
            DispatchQueue.main.async {
                self?.finish(host: host, image: image)
            }
        }).resume()
    }

    private func finish(host: String, image: UIImage?) {
        if let image {
            self.images[host] = image
        } else {
            self.failed.insert(host)
        }
        let callbacks = self.waiting.removeValue(forKey: host) ?? []
        for callback in callbacks {
            callback(image)
        }
    }
}

public final class MadLinksPlatformIcons {
    public static let shared = MadLinksPlatformIcons()

    private var images: [String: UIImage] = [:]
    private var waiting: [String: [(UIImage?) -> Void]] = [:]
    private var failedAt: [String: Double] = [:]
    private let ioQueue = DispatchQueue(label: "mad.platform-icons", qos: .utility)

    private lazy var directory: URL? = {
        guard let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first else {
            return nil
        }
        let directory = caches.appendingPathComponent("mad-platform-icons", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }()

    private static func fileName(_ key: String) -> String {
        var hash: UInt64 = 0xcbf29ce484222325
        for byte in key.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x100000001b3
        }
        return String(hash, radix: 16) + ".png"
    }

    private static func render(_ icon: UIImage) -> UIImage {
        let size = CGSize(width: 60.0, height: 60.0)
        return UIGraphicsImageRenderer(size: size).image { _ in
            UIBezierPath(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: 14.0).addClip()
            icon.draw(in: CGRect(origin: .zero, size: size))
        }
    }

    public func cached(url: URL) -> UIImage? {
        return self.images[url.absoluteString]
    }

    public func load(url: URL, completion: @escaping (UIImage?) -> Void) {
        let key = url.absoluteString
        if let image = self.images[key] {
            completion(image)
            return
        }
        if let failedAt = self.failedAt[key], CFAbsoluteTimeGetCurrent() - failedAt < 5.0 * 60.0 {
            completion(nil)
            return
        }
        if self.waiting[key] != nil {
            self.waiting[key]?.append(completion)
            return
        }
        self.waiting[key] = [completion]
        let file = self.directory?.appendingPathComponent(MadLinksPlatformIcons.fileName(key))
        self.ioQueue.async { [weak self] in
            if let file, let data = try? Data(contentsOf: file), let image = UIImage(data: data) {
                let rendered = MadLinksPlatformIcons.render(image)
                DispatchQueue.main.async {
                    self?.finish(key: key, image: rendered)
                }
                return
            }
            var request = URLRequest(url: url)
            request.timeoutInterval = 15.0
            URLSession.shared.dataTask(with: request, completionHandler: { data, response, _ in
                var rendered: UIImage?
                if let data, (response as? HTTPURLResponse)?.statusCode == 200, data.count < 512 * 1024, let image = UIImage(data: data) {
                    rendered = MadLinksPlatformIcons.render(image)
                    if let file {
                        try? data.write(to: file, options: .atomic)
                    }
                }
                DispatchQueue.main.async {
                    self?.finish(key: key, image: rendered)
                }
            }).resume()
        }
    }

    private func finish(key: String, image: UIImage?) {
        if let image {
            self.images[key] = image
            self.failedAt.removeValue(forKey: key)
        } else {
            self.failedAt[key] = CFAbsoluteTimeGetCurrent()
        }
        let callbacks = self.waiting.removeValue(forKey: key) ?? []
        for callback in callbacks {
            callback(image)
        }
    }
}

public extension MadLinksUI {
    static func setIcon(platform: String, iconURL: URL? = nil, apply: @escaping (UIImage?) -> Void) {
        guard let url = iconURL ?? MadLinksPlatformRegistry.shared.iconURL(platform) else {
            apply(MadLinksUI.icon(platform))
            return
        }
        if let cached = MadLinksPlatformIcons.shared.cached(url: url) {
            apply(cached)
            return
        }
        apply(MadLinksUI.icon(platform))
        MadLinksPlatformIcons.shared.load(url: url, completion: { image in
            if let image {
                apply(image)
            }
        })
    }

    static func setIcon(for account: MadLinksAccount, apply: @escaping (UIImage?) -> Void) {
        guard account.usesFavicon, let host = account.faviconHost else {
            MadLinksUI.setIcon(platform: account.platform, apply: apply)
            return
        }
        if let url = MadLinksPlatformRegistry.shared.faviconURL(host: host) {
            if let cached = MadLinksPlatformIcons.shared.cached(url: url) {
                apply(cached)
                return
            }
            apply(MadLinksFavicons.shared.cached(host: host) ?? MadLinksUI.icon(account.platform))
            MadLinksPlatformIcons.shared.load(url: url, completion: { image in
                if let image {
                    apply(image)
                }
            })
            return
        }
        if let cached = MadLinksFavicons.shared.cached(host: host) {
            apply(cached)
            return
        }
        apply(MadLinksUI.icon(account.platform))
        MadLinksFavicons.shared.load(host: host, completion: { image in
            if let image {
                apply(image)
            }
        })
    }
}

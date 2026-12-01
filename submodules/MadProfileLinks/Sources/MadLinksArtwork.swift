import Foundation
import UIKit

public final class MadLinksArtwork {
    public static let shared = MadLinksArtwork()

    private let cache = NSCache<NSString, UIImage>()
    private var waiting: [String: [(UIImage?) -> Void]] = [:]
    private var failedAt: [String: Double] = [:]

    init() {
        self.cache.countLimit = 64
    }

    public func cached(url: String) -> UIImage? {
        return self.cache.object(forKey: url as NSString)
    }

    public func load(url: String, completion: @escaping (UIImage?) -> Void) {
        assert(Thread.isMainThread)
        if let image = self.cache.object(forKey: url as NSString) {
            completion(image)
            return
        }
        if let failedAt = self.failedAt[url], CFAbsoluteTimeGetCurrent() - failedAt < 60.0 {
            completion(nil)
            return
        }
        if self.waiting[url] != nil {
            self.waiting[url]?.append(completion)
            return
        }
        guard let requestUrl = URL(string: url), requestUrl.scheme?.lowercased() == "https" else {
            completion(nil)
            return
        }
        self.waiting[url] = [completion]
        var request = URLRequest(url: requestUrl)
        request.timeoutInterval = 15.0
        URLSession.shared.dataTask(with: request, completionHandler: { [weak self] data, response, _ in
            var image: UIImage?
            if let data, (response as? HTTPURLResponse)?.statusCode == 200, data.count < 2 * 1024 * 1024, let decoded = UIImage(data: data) {
                image = MadLinksArtwork.render(decoded)
            }
            DispatchQueue.main.async {
                self?.finish(url: url, image: image)
            }
        }).resume()
    }

    private static func render(_ image: UIImage) -> UIImage {
        let side: CGFloat = 112.0
        let size = CGSize(width: side, height: side)
        let source = image.size
        guard source.width > 0.0, source.height > 0.0 else {
            return image
        }
        let scale = max(side / source.width, side / source.height)
        let drawSize = CGSize(width: source.width * scale, height: source.height * scale)
        return UIGraphicsImageRenderer(size: size).image { _ in
            UIBezierPath(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: 16.0).addClip()
            image.draw(in: CGRect(x: (side - drawSize.width) / 2.0, y: (side - drawSize.height) / 2.0, width: drawSize.width, height: drawSize.height))
        }
    }

    private func finish(url: String, image: UIImage?) {
        if let image {
            self.cache.setObject(image, forKey: url as NSString)
            self.failedAt.removeValue(forKey: url)
        } else {
            self.failedAt[url] = CFAbsoluteTimeGetCurrent()
        }
        let callbacks = self.waiting.removeValue(forKey: url) ?? []
        for callback in callbacks {
            callback(image)
        }
    }
}

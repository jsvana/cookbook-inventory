import UIKit

enum ImageUtils {
    static func downsizedJPEGData(from image: UIImage, maxWidth: CGFloat = 800, compressionQuality: CGFloat = 0.7) -> Data? {
        let scale = min(1.0, maxWidth / image.size.width)
        let newSize = CGSize(width: image.size.width * scale, height: image.size.height * scale)

        let renderer = UIGraphicsImageRenderer(size: newSize)
        let resized = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
        return resized.jpegData(compressionQuality: compressionQuality)
    }

    static func downsizedJPEGData(from data: Data, maxWidth: CGFloat = 800) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        return downsizedJPEGData(from: image, maxWidth: maxWidth)
    }
}

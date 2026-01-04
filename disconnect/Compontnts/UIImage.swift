import UIKit

extension UIImage {
    func resized(maxLength: CGFloat) -> UIImage {
        let maxSide = max(size.width, size.height)
        if maxSide <= maxLength { return self }

        let scale = maxLength / maxSide
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)

        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            self.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}

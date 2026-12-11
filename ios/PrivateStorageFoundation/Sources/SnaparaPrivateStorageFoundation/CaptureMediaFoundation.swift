#if os(iOS)
import AVFoundation
import Foundation
import ImageIO
import UniformTypeIdentifiers

struct CaptureDeviceAvailability {
    let authorization: AVAuthorizationStatus
    let front: Bool
    let rear: Bool

    static func inspect() -> Self {
        Self(
            authorization: AVCaptureDevice.authorizationStatus(for: .video),
            front: AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front) != nil,
            rear: AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) != nil
        )
    }
}

enum CaptureThumbnailError: Error {
    case invalidInput
    case cannotEncode
}

/// A separate derivative. The source Data is immutable and the API neither
/// opens the photo library nor persists bytes.
struct CaptureThumbnail {
    private static let supported = [UTType.jpeg.identifier, UTType.png.identifier, UTType.heic.identifier]

    static func jpeg(from original: Data) throws -> Data {
        guard !original.isEmpty, original.count <= 2 * 1024 * 1024,
              let source = CGImageSourceCreateWithData(original as CFData, [
                kCGImageSourceShouldCache: false
              ] as CFDictionary),
              let type = CGImageSourceGetType(source) as String?,
              supported.contains(type),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = (properties[kCGImagePropertyPixelWidth] as? NSNumber)?.intValue,
              let height = (properties[kCGImagePropertyPixelHeight] as? NSNumber)?.intValue,
              (1...8192).contains(width), (1...8192).contains(height),
              width * height <= 24_000_000,
              let derivative = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: 512
              ] as CFDictionary) else {
            throw CaptureThumbnailError.invalidInput
        }
        let output = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(
            output as CFMutableData, UTType.jpeg.identifier as CFString, 1, nil
        ) else {
            throw CaptureThumbnailError.cannotEncode
        }
        CGImageDestinationAddImage(destination, derivative, [
            kCGImageDestinationLossyCompressionQuality: 0.82
        ] as CFDictionary)
        guard CGImageDestinationFinalize(destination), output.length <= 128 * 1024 else {
            throw CaptureThumbnailError.cannotEncode
        }
        return output as Data
    }
}
#endif

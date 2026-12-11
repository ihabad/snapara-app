
#if os(iOS)
import CoreGraphics
import ImageIO
import Vision

/// Run off the main thread on a reduced, in-memory frame from an authorized
/// capture source. This returns framing state only and retains no landmarks.
enum PoseFramingFoundation {
    enum Guidance: Equatable {
        case unavailable
        case noPerson
        case multiplePeople
        case lowConfidence
        case partialVisibility
        case insideFrame
    }

    static func inspect(_ frame: CGImage, orientation: CGImagePropertyOrientation) -> Guidance {
        guard frame.width > 0, frame.height > 0, frame.width * frame.height <= 1_048_576 else {
            return .unavailable
        }
        let request = VNDetectHumanBodyPoseRequest()
        let handler = VNImageRequestHandler(cgImage: frame, orientation: orientation, options: [:])
        do {
            try handler.perform([request])
            let observations = request.results ?? []
            guard let observation = observations.first else { return .noPerson }
            guard observations.count == 1 else { return .multiplePeople }
            let points = try observation.recognizedPoints(.all)
            let shoulders = [points[.leftShoulder], points[.rightShoulder]]
            guard shoulders.allSatisfy({ ($0?.confidence ?? 0) >= 0.55 }) else {
                return .lowConfidence
            }
            let torso = shoulders + [points[.leftHip], points[.rightHip]]
            guard torso.allSatisfy({ point in
                guard let point, point.confidence >= 0.55 else { return false }
                return (0.06...0.94).contains(point.location.x) &&
                    (0.06...0.94).contains(point.location.y)
            }) else { return .partialVisibility }
            return .insideFrame
        } catch {
            return .unavailable
        }
    }
}
#endif

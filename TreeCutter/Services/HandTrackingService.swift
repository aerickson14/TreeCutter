import ARKit
import RealityKit

@Observable
class HandTrackingService {
    private(set) var session: ARKitSession?
    private(set) var handTracking: HandTrackingProvider?
    
    var leftHandEntity: Entity?
    var rightHandEntity: Entity?
    var chainsawEntity: Entity?
    var chainsawBladeEntity: Entity?
    
    func setup() async {
        let session = ARKitSession()
        let handTracking = HandTrackingProvider()
        
        self.session = session
        self.handTracking = handTracking
        
        do {
            try await session.run([handTracking])
        } catch {
            print("❌ Failed to start hand tracking: \(error)")
        }
    }
    
    func startTracking(onUpdate: @escaping (HandAnchor) -> Void) async {
        guard let handTracking else { return }
        
        for await update in handTracking.anchorUpdates {
            updateHandPositions(for: update.anchor)
            onUpdate(update.anchor)
        }
    }
    
    private func updateHandPositions(for anchor: HandAnchor) {
        let handTransform = anchor.originFromAnchorTransform
        let wristPosition = SIMD3<Float>(handTransform.columns.3.x, handTransform.columns.3.y, handTransform.columns.3.z)
        let handRotation = simd_quatf(handTransform)
        
        if anchor.chirality == .right {
            guard let chainsawEntity, let rightHandEntity else { return }
            
            chainsawEntity.transform = Transform(matrix: handTransform)
            
            let rotationX = simd_quatf(angle: .pi / 4, axis: [1, 0, 0])
            let rotationZ = simd_quatf(angle: .pi / 2, axis: [0, 0, 1])
            chainsawEntity.orientation *= rotationX * rotationZ
            
            chainsawEntity.position += chainsawEntity.transform.rotation.act([0, 0.1, 0])
            
            let rightPalmOffset = handRotation.act([-0.08, 0, 0])
            rightHandEntity.position = wristPosition + rightPalmOffset
        } else if anchor.chirality == .left {
            guard let leftHandEntity else { return }
            let leftPalmOffset = handRotation.act([0.08, 0, 0])
            leftHandEntity.position = wristPosition + leftPalmOffset
        }
    }
}


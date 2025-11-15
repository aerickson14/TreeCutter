import RealityKit
import Foundation

class ExplosionService {
    private var buttonPressed = false
    private var explosionTriggeredAt: Date?
    private let buttonRestPosition: Float = 0.075
    private let buttonPressedPosition: Float = 0.03
    
    var explosionButton: Entity?
    var buttonBase: Entity?
    var dynamicLogs: [Entity] = []
    
    var onExplosionTriggered: (() -> Void)?
    
    func updateButtonPress(leftHandEntity: Entity?) {
        guard let explosionButton, let buttonBase, let leftHandEntity else { return }
        
        let buttonWorldPos = explosionButton.position(relativeTo: nil)
        let handPos = leftHandEntity.position(relativeTo: nil)
        
        let distance = simd_distance(buttonWorldPos, handPos)
        
        if distance < 0.12 {
            let handLocalPos = leftHandEntity.position(relativeTo: buttonBase)
            let targetY = max(buttonPressedPosition, handLocalPos.y - 0.05)
            let newY = max(min(targetY, buttonRestPosition), buttonPressedPosition)
            
            explosionButton.position.y = newY
            
            if newY <= buttonPressedPosition + 0.005 && !buttonPressed {
                buttonPressed = true
                triggerExplosion()
            }
        } else {
            if explosionButton.position.y != buttonRestPosition {
                if explosionButton.position.y < buttonRestPosition {
                    explosionButton.position.y = min(explosionButton.position.y + 0.01, buttonRestPosition)
                } else {
                    explosionButton.position.y = buttonRestPosition
                }
            }
            
            if distance > 0.2 && buttonPressed {
                buttonPressed = false
            }
        }
    }
    
    private func triggerExplosion() {
        explosionTriggeredAt = Date()
        onExplosionTriggered?()
    }
    
    func cleanupExplosionLogs() {
        guard let explosionTime = explosionTriggeredAt else { return }
        
        let elapsed = Date().timeIntervalSince(explosionTime)
        if elapsed > 10.0 {
            for log in dynamicLogs {
                log.removeFromParent()
            }
            dynamicLogs.removeAll()
            explosionTriggeredAt = nil
        }
    }
    
    func addDynamicLog(_ log: Entity) {
        dynamicLogs.append(log)
    }
}


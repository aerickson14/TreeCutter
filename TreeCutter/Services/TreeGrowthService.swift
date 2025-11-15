import RealityKit
import Foundation

class TreeGrowthService {
    private var growingPieces: [Entity: GrowthInfo] = [:]
    private var lastCollisionUpdate: Date = Date()
    
    struct GrowthInfo {
        let baseHeight: Float
        let startTime: Date
        let targetHeight: Float
        let baseY: Float
        let startHeight: Float
    }
    
    func registerGrowingPiece(_ piece: Entity, baseHeight: Float, targetHeight: Float, baseY: Float, startHeight: Float) {
        growingPieces[piece] = GrowthInfo(
            baseHeight: baseHeight,
            startTime: Date(),
            targetHeight: targetHeight,
            baseY: baseY,
            startHeight: startHeight
        )
    }
    
    func unregisterGrowingPiece(_ piece: Entity) {
        growingPieces.removeValue(forKey: piece)
    }
    
    func updateGrowth() {
        let now = Date()
        let growthRate: Float = 0.3
        
        for (piece, info) in growingPieces {
            let elapsed = Float(now.timeIntervalSince(info.startTime))
            let targetHeightForNow = min(info.startHeight + (elapsed * growthRate), info.targetHeight)
            
            let currentScale = piece.scale
            let currentHeight = info.baseHeight * currentScale.y
            
            if currentHeight < targetHeightForNow {
                let newScale = targetHeightForNow / info.baseHeight
                let newPosition = SIMD3<Float>(
                    piece.position.x,
                    info.baseY + (targetHeightForNow / 2),
                    piece.position.z
                )
                
                piece.move(
                    to: Transform(scale: [1, newScale, 1], rotation: piece.orientation, translation: newPosition),
                    relativeTo: piece.parent,
                    duration: 0.1,
                    timingFunction: .easeInOut
                )
                
                if now.timeIntervalSince(lastCollisionUpdate) > 0.3 {
                    piece.components[CollisionComponent.self] = CollisionComponent(
                        shapes: [ShapeResource.generateCapsule(height: targetHeightForNow, radius: 0.15)],
                        isStatic: true
                    )
                    lastCollisionUpdate = now
                }
            }
            
            if targetHeightForNow >= info.targetHeight {
                growingPieces[piece] = GrowthInfo(
                    baseHeight: info.baseHeight,
                    startTime: now,
                    targetHeight: info.targetHeight + 2.0,
                    baseY: info.baseY,
                    startHeight: info.targetHeight
                )
            }
        }
    }
}


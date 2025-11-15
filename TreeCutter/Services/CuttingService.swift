import RealityKit
import Foundation

class CuttingService {
    private var bladePositionHistory: [SIMD3<Float>] = []
    private var activeCutAttempts: [ObjectIdentifier: CutAttempt] = [:]
    private var lastCutTimes: [ObjectIdentifier: Date] = [:]
    
    private let maxHistoryCount = 15
    private let cutAttemptTimeout: TimeInterval = 2.0
    private let cutCooldown: TimeInterval = 1.0
    private let minSwipeSpeed: Float = 0.3
    
    var onCutDetected: ((Entity, CutPlane) -> Void)?
    
    func updateCutDetection(bladeEntity: Entity?, cuttablePieces: [Entity]) {
        guard let bladeEntity else { return }
        
        let bladePos = bladeEntity.position(relativeTo: nil)
        let now = Date()
        
        bladePositionHistory.append(bladePos)
        if bladePositionHistory.count > maxHistoryCount {
            bladePositionHistory.removeFirst()
        }
        
        cleanupExpiredAttempts(at: now)
        
        for piece in cuttablePieces {
            processCutAttempt(for: piece, bladePos: bladePos, at: now)
        }
    }
    
    private func cleanupExpiredAttempts(at time: Date) {
        var expiredAttempts: [ObjectIdentifier] = []
        for (pieceId, attempt) in activeCutAttempts {
            if time.timeIntervalSince(attempt.entryTime) > cutAttemptTimeout {
                expiredAttempts.append(pieceId)
            }
        }
        for pieceId in expiredAttempts {
            activeCutAttempts.removeValue(forKey: pieceId)
        }
    }
    
    private func processCutAttempt(for piece: Entity, bladePos: SIMD3<Float>, at now: Date) {
        guard let visualBounds = piece.visualBounds(relativeTo: nil) as BoundingBox? else { return }
        
        let piecePos = piece.position(relativeTo: nil)
        let pieceRadius: Float = 0.15
        let pieceBaseY = visualBounds.min.y
        let pieceTopY = visualBounds.max.y
        
        let horizontalDistance = simd_distance(
            SIMD2<Float>(bladePos.x, bladePos.z),
            SIMD2<Float>(piecePos.x, piecePos.z)
        )
        
        let verticalInRange = bladePos.y > pieceBaseY && bladePos.y < pieceTopY
        let isInsideTree = horizontalDistance < pieceRadius && verticalInRange
        
        let pieceId = ObjectIdentifier(piece)
        
        if isInsideTree {
            handleBladeEntry(pieceId: pieceId, bladePos: bladePos, piecePos: piecePos)
        } else {
            handleBladeExit(pieceId: pieceId, piece: piece, bladePos: bladePos, piecePos: piecePos, pieceBaseY: pieceBaseY, pieceTopY: pieceTopY, at: now)
        }
    }
    
    private func handleBladeEntry(pieceId: ObjectIdentifier, bladePos: SIMD3<Float>, piecePos: SIMD3<Float>) {
        if activeCutAttempts[pieceId] == nil {
            let entryNormal = normalize(SIMD3<Float>(
                bladePos.x - piecePos.x,
                0,
                bladePos.z - piecePos.z
            ))
            activeCutAttempts[pieceId] = CutAttempt(
                entryPoint: bladePos,
                entryTime: Date(),
                entryNormal: entryNormal,
                isInsideTree: true
            )
        }
    }
    
    private func handleBladeExit(pieceId: ObjectIdentifier, piece: Entity, bladePos: SIMD3<Float>, piecePos: SIMD3<Float>, pieceBaseY: Float, pieceTopY: Float, at now: Date) {
        guard let cutAttempt = activeCutAttempts[pieceId], cutAttempt.isInsideTree else {
            activeCutAttempts.removeValue(forKey: pieceId)
            return
        }
        
        if let lastCutTime = lastCutTimes[pieceId],
           now.timeIntervalSince(lastCutTime) < cutCooldown {
            activeCutAttempts.removeValue(forKey: pieceId)
            return
        }
        
        let exitPoint = bladePos
        let exitNormal = normalize(SIMD3<Float>(
            exitPoint.x - piecePos.x,
            0,
            exitPoint.z - piecePos.z
        ))
        
        let dotProduct = simd_dot(cutAttempt.entryNormal, exitNormal)
        
        if dotProduct < -0.3 {
            let swipeDistance = simd_distance(cutAttempt.entryPoint, exitPoint)
            let swipeTime = now.timeIntervalSince(cutAttempt.entryTime)
            let swipeSpeed = swipeDistance / Float(swipeTime)
            
            if swipeSpeed >= minSwipeSpeed {
                let cutHeight = (cutAttempt.entryPoint.y + exitPoint.y) / 2.0
                
                if cutHeight > pieceBaseY + 0.1 && cutHeight < pieceTopY - 0.1 {
                    if let cutPlane = calculateCutPlane(
                        entry: cutAttempt.entryPoint,
                        exit: exitPoint,
                        treeCenter: piecePos,
                        cutHeight: cutHeight
                    ) {
                        onCutDetected?(piece, cutPlane)
                        lastCutTimes[pieceId] = now
                    }
                }
            }
        }
        
        activeCutAttempts.removeValue(forKey: pieceId)
    }
    
    func calculateCutPlane(entry: SIMD3<Float>, exit: SIMD3<Float>, treeCenter: SIMD3<Float>, cutHeight: Float) -> CutPlane? {
        let cutVector = exit - entry
        let cutVectorXZ = normalize(SIMD2<Float>(cutVector.x, cutVector.z))
        
        let planeNormal = normalize(SIMD3<Float>(-cutVectorXZ.y, 0, cutVectorXZ.x))
        
        let cutPosition = SIMD3<Float>(
            (entry.x + exit.x) / 2.0,
            cutHeight,
            (entry.z + exit.z) / 2.0
        )
        
        let verticalAxis = SIMD3<Float>(0, 1, 0)
        let angle = acos(simd_clamp(simd_dot(planeNormal, verticalAxis), -1.0, 1.0))
        
        return CutPlane(
            position: cutPosition,
            normal: planeNormal,
            angle: angle,
            entryPoint: entry,
            exitPoint: exit
        )
    }
    
    func removeCutAttempt(for piece: Entity) {
        let pieceId = ObjectIdentifier(piece)
        activeCutAttempts.removeValue(forKey: pieceId)
        lastCutTimes.removeValue(forKey: pieceId)
    }
}


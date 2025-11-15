import SwiftUI
import RealityKit
import ARKit

@Observable
class ImmersiveViewModel {
    var rootEntity = Entity()
    
    private let handTrackingService = HandTrackingService()
    private let physicsService = PhysicsService()
    private let cuttingService = CuttingService()
    private let treeGrowthService = TreeGrowthService()
    private let explosionService = ExplosionService()
    
    private var cuttablePieces: [Entity] = []
    
    func setupScene() async {
        await handTrackingService.setup()
        setupEntities()
        physicsService.setupPhysicsSimulation(on: rootEntity)
        
        try? await Task.sleep(for: .seconds(3))
        spawnTree()
    }
    
    private func setupEntities() {
        let (chainsaw, blade) = EntityFactory.createChainsaw()
        handTrackingService.chainsawEntity = chainsaw
        handTrackingService.chainsawBladeEntity = blade
        rootEntity.addChild(chainsaw)
        
        let leftHand = EntityFactory.createHandEntity()
        handTrackingService.leftHandEntity = leftHand
        rootEntity.addChild(leftHand)
        
        let rightHand = EntityFactory.createHandEntity()
        handTrackingService.rightHandEntity = rightHand
        rootEntity.addChild(rightHand)
        
        let (buttonBase, button) = EntityFactory.createExplosionButton()
        explosionService.buttonBase = buttonBase
        explosionService.explosionButton = button
        rootEntity.addChild(buttonBase)
        
        let floor = EntityFactory.createFloor()
        rootEntity.addChild(floor)
    }
    
    private func spawnTree() {
        let tree = EntityFactory.createTree(
            at: [0, 0.05, -0.7],
            baseHeight: 1.0,
            startHeight: 0.1,
            targetHeight: 4.0
        )
        
        rootEntity.addChild(tree)
        cuttablePieces.append(tree)
        
        if let growingComponent = tree.components[GrowingComponent.self] {
            treeGrowthService.registerGrowingPiece(
                tree,
                baseHeight: growingComponent.baseHeight,
                targetHeight: growingComponent.targetHeight,
                baseY: growingComponent.baseY,
                startHeight: growingComponent.startHeight
            )
        }
    }
    
    func setupCollisionDetection(scene: RealityViewContent) {
        physicsService.setupCollisionDetection(scene: scene)
        setupServiceCallbacks()
    }
    
    private func setupServiceCallbacks() {
        cuttingService.onCutDetected = { [weak self] piece, cutPlane in
            self?.handleCut(piece: piece, cutPlane: cutPlane)
        }
        
        explosionService.onExplosionTriggered = { [weak self] in
            self?.handleExplosion()
        }
    }
    
    func startUpdateLoop() async {
        await handTrackingService.startTracking { [weak self] _ in
            guard let self = self else { return }
            self.updateSystems()
        }
    }
    
    private func updateSystems() {
        cuttingService.updateCutDetection(
            bladeEntity: handTrackingService.chainsawBladeEntity,
            cuttablePieces: cuttablePieces
        )
        explosionService.updateButtonPress(leftHandEntity: handTrackingService.leftHandEntity)
        treeGrowthService.updateGrowth()
        explosionService.cleanupExplosionLogs()
    }
    
    private func handleCut(piece: Entity, cutPlane: CutPlane) {
        guard let bounds = piece.visualBounds(relativeTo: nil) as BoundingBox? else { return }
        
        let pieceBaseY = bounds.min.y
        let pieceTopY = bounds.max.y
        let cutHeight = cutPlane.position.y
        
        guard cutHeight > pieceBaseY + 0.1 && cutHeight < pieceTopY - 0.1 else { return }
        
        let cutVector = cutPlane.exitPoint - cutPlane.entryPoint
        let cutDirection = normalize(SIMD3<Float>(cutVector.x, 0, cutVector.z))
        
        let bottomHeight = cutHeight - pieceBaseY
        let topHeight = pieceTopY - cutHeight
        
        let radius: Float = 0.15
        let baseHeight: Float = 1.0
        
        let bottomPos = SIMD3<Float>(
            piece.position.x,
            pieceBaseY + bottomHeight / 2,
            piece.position.z
        )
        
        let bottomTrunk = EntityFactory.createCutPiece(
            height: bottomHeight,
            radius: radius,
            position: bottomPos,
            isDynamic: false,
            mass: 0,
            baseHeight: baseHeight
        )
        
        let comOffset = cutDirection * (radius * 0.3)
        let topPos = SIMD3<Float>(
            piece.position.x + comOffset.x,
            cutHeight + topHeight / 2,
            piece.position.z + comOffset.z
        )
        
        let massPerMeter: Float = 75.0
        let topTrunk = EntityFactory.createCutPiece(
            height: topHeight,
            radius: radius,
            position: topPos,
            isDynamic: true,
            mass: topHeight * massPerMeter,
            baseHeight: baseHeight
        )
        
        if let parent = piece.parent {
            cuttablePieces.removeAll { $0 == piece }
            treeGrowthService.unregisterGrowingPiece(piece)
            cuttingService.removeCutAttempt(for: piece)
            
            cuttablePieces.append(bottomTrunk)
            treeGrowthService.registerGrowingPiece(
                bottomTrunk,
                baseHeight: baseHeight,
                targetHeight: bottomHeight + 2.0,
                baseY: pieceBaseY,
                startHeight: bottomHeight
            )
            
            if let growingComponent = bottomTrunk.components[GrowingComponent.self] {
                var updated = growingComponent
                updated.targetHeight = bottomHeight + 2.0
                updated.startHeight = bottomHeight
                bottomTrunk.components[GrowingComponent.self] = updated
            }
            
            parent.addChild(bottomTrunk)
            parent.addChild(topTrunk)
            piece.removeFromParent()
            
            explosionService.addDynamicLog(topTrunk)
            
            guard let chainsawEntity = handTrackingService.chainsawEntity else { return }
            let chainsawPos = chainsawEntity.position(relativeTo: nil)
            let pushDirection = normalize(SIMD3<Float>(
                chainsawPos.x - piece.position.x,
                0,
                chainsawPos.z - piece.position.z
            ))
            
            let torqueAxis = simd_cross([0, 1, 0], cutDirection)
            let torqueMagnitude: Float = 8.0
            let initialTorque = torqueAxis * torqueMagnitude
            let linearImpulse = -pushDirection * 2.5
            
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(50))
                physicsService.applyImpulse(to: topTrunk, linear: linearImpulse, angular: initialTorque)
            }
        }
    }
    
    private func handleExplosion() {
        guard let explosionButton = explosionService.explosionButton else { return }
        
        let explosionCenter = explosionButton.position(relativeTo: nil)
        physicsService.applyExplosionForce(
            to: explosionService.dynamicLogs,
            from: explosionCenter,
            force: 15.0,
            upwardBias: 8.0
        )
    }
}

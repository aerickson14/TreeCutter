import RealityKit
import SwiftUI

class EntityFactory {
    static func createChainsaw() -> (chainsaw: Entity, blade: Entity) {
        let chainsawBody = ModelEntity(
            mesh: .generateBox(width: 0.05, height: 0.2, depth: 0.02),
            materials: [SimpleMaterial(color: .red, isMetallic: false)]
        )
        
        let chainsawBlade = ModelEntity(
            mesh: .generateBox(width: 0.03, height: 0.3, depth: 0.005),
            materials: [SimpleMaterial(color: .gray, isMetallic: true)]
        )
        chainsawBlade.position = [0, 0.25, 0]
        
        let chainsaw = Entity()
        chainsaw.addChild(chainsawBody)
        chainsaw.addChild(chainsawBlade)
        
        var chainsawCollision = CollisionComponent(
            shapes: [ShapeResource.generateBox(width: 0.03, height: 0.3, depth: 0.005)],
            isStatic: false
        )
        chainsawCollision.filter = CollisionFilter(group: .all, mask: .all)
        chainsaw.components[CollisionComponent.self] = chainsawCollision
        
        let chainsawPhysics = PhysicsBodyComponent(
            shapes: [ShapeResource.generateBox(width: 0.03, height: 0.3, depth: 0.005)],
            mass: 0.1,
            mode: .kinematic
        )
        chainsaw.components[PhysicsBodyComponent.self] = chainsawPhysics
        
        return (chainsaw, chainsawBlade)
    }
    
    static func createHandEntity() -> Entity {
        let hand = Entity()
        
        var physics = PhysicsBodyComponent(
            shapes: [ShapeResource.generateSphere(radius: 0.08)],
            mass: 1.0,
            mode: .kinematic
        )
        physics.material = PhysicsMaterialResource.generate(friction: 0.8, restitution: 0.2)
        hand.components[PhysicsBodyComponent.self] = physics
        hand.components[CollisionComponent.self] = CollisionComponent(
            shapes: [ShapeResource.generateSphere(radius: 0.08)],
            isStatic: false
        )
        
        return hand
    }
    
    static func createExplosionButton() -> (base: Entity, button: Entity) {
        let base = ModelEntity(
            mesh: .generateBox(width: 0.22, height: 0.1, depth: 0.22),
            materials: [SimpleMaterial(color: .gray, isMetallic: false)]
        )
        base.position = [-0.5, 0.8, 0]
        
        let button = ModelEntity(
            mesh: .generateCylinder(height: 0.05, radius: 0.1),
            materials: [SimpleMaterial(color: .red, isMetallic: false)]
        )
        
        button.position = [0, 0.075, 0]
        
        button.components[CollisionComponent.self] = CollisionComponent(
            shapes: [ShapeResource.generateCapsule(height: 0.05, radius: 0.1)],
            isStatic: true
        )
        
        button.name = "explosion_button"
        base.addChild(button)
        
        return (base, button)
    }
    
    static func createTree(at position: SIMD3<Float>, baseHeight: Float = 1.0, startHeight: Float = 0.1, targetHeight: Float = 4.0) -> Entity {
        let baseY: Float = 0.0
        
        let treeTrunk = ModelEntity(
            mesh: .generateCylinder(height: baseHeight, radius: 0.15),
            materials: [SimpleMaterial(color: .brown, isMetallic: false)]
        )
        
        treeTrunk.scale = [1, startHeight / baseHeight, 1]
        treeTrunk.position = position
        
        treeTrunk.components[CollisionComponent.self] = CollisionComponent(
            shapes: [ShapeResource.generateCapsule(height: startHeight, radius: 0.15)],
            isStatic: true
        )
        
        treeTrunk.name = "tree_trunk"
        
        treeTrunk.components[CuttableComponent.self] = CuttableComponent()
        treeTrunk.components[GrowingComponent.self] = GrowingComponent(
            baseHeight: baseHeight,
            targetHeight: targetHeight,
            baseY: baseY,
            startHeight: startHeight
        )
        
        return treeTrunk
    }
    
    static func createFloor() -> Entity {
        var material = SimpleMaterial()
        material.color = .init(tint: .green)
        material.roughness = .float(1.0)
        material.metallic = .float(0.0)
        
        let floor = ModelEntity(
            mesh: .generatePlane(width: 50, depth: 50),
            materials: [material]
        )
        floor.position = [0, 0, 0]
        
        floor.components[CollisionComponent.self] = CollisionComponent(
            shapes: [ShapeResource.generateBox(width: 50, height: 0.1, depth: 50)],
            isStatic: true
        )
        
        var physicsBody = PhysicsBodyComponent(
            shapes: [ShapeResource.generateBox(width: 50, height: 0.1, depth: 50)],
            mass: 0,
            mode: .static
        )
        physicsBody.material = PhysicsMaterialResource.generate(
            friction: 0.9,
            restitution: 0.1
        )
        floor.components[PhysicsBodyComponent.self] = physicsBody
        
        return floor
    }
    
    static func createCutPiece(
        height: Float,
        radius: Float = 0.15,
        position: SIMD3<Float>,
        isDynamic: Bool,
        mass: Float,
        baseHeight: Float = 1.0
    ) -> Entity {
        let trunk = ModelEntity(
            mesh: .generateCylinder(height: baseHeight, radius: radius),
            materials: [SimpleMaterial(color: .brown, isMetallic: false)]
        )
        trunk.scale = [1, height / baseHeight, 1]
        trunk.position = position
        
        trunk.components[CollisionComponent.self] = CollisionComponent(
            shapes: [ShapeResource.generateCapsule(height: height, radius: radius)],
            isStatic: !isDynamic
        )
        
        if isDynamic {
            var physicsBody = PhysicsBodyComponent(
                shapes: [ShapeResource.generateCapsule(height: height, radius: radius)],
                mass: mass,
                mode: .dynamic
            )
            physicsBody.material = PhysicsMaterialResource.generate(
                friction: 0.6,
                restitution: 0.1
            )
            physicsBody.angularDamping = 3.0
            physicsBody.linearDamping = 2.5
            
            trunk.components[PhysicsBodyComponent.self] = physicsBody
            trunk.components[ExplosionTargetComponent.self] = ExplosionTargetComponent()
        } else {
            var physicsBody = PhysicsBodyComponent(
                shapes: [ShapeResource.generateCapsule(height: height, radius: radius)],
                mass: 0,
                mode: .static
            )
            physicsBody.material = PhysicsMaterialResource.generate(
                friction: 0.3,
                restitution: 0.1
            )
            trunk.components[PhysicsBodyComponent.self] = physicsBody
            trunk.components[CuttableComponent.self] = CuttableComponent()
        }
        
        trunk.name = isDynamic ? "cut_top_\(UUID().uuidString.prefix(8))" : "cut_bottom_\(UUID().uuidString.prefix(8))"
        
        return trunk
    }
}


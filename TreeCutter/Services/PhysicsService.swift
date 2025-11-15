import RealityKit
import SwiftUI

class PhysicsService {
    private var collisionSubscription: EventSubscription?
    var onCollision: ((CollisionEvents.Began) -> Void)?
    
    func setupPhysicsSimulation(on entity: Entity) {
        var physicsSimulation = PhysicsSimulationComponent()
        physicsSimulation.gravity = [0, -9.8, 0]
        entity.components[PhysicsSimulationComponent.self] = physicsSimulation
    }
    
    func setupCollisionDetection(scene: RealityViewContent) {
        collisionSubscription = scene.subscribe(to: CollisionEvents.Began.self) { [weak self] event in
            self?.onCollision?(event)
        }
    }
    
    func createStaticBody(height: Float, radius: Float, friction: Float = 0.3, restitution: Float = 0.1) -> PhysicsBodyComponent {
        var body = PhysicsBodyComponent(
            shapes: [ShapeResource.generateCapsule(height: height, radius: radius)],
            mass: 0,
            mode: .static
        )
        body.material = PhysicsMaterialResource.generate(friction: friction, restitution: restitution)
        return body
    }
    
    func createDynamicBody(height: Float, radius: Float, mass: Float, friction: Float = 0.6, restitution: Float = 0.1, angularDamping: Float = 3.0, linearDamping: Float = 2.5) -> PhysicsBodyComponent {
        var body = PhysicsBodyComponent(
            shapes: [ShapeResource.generateCapsule(height: height, radius: radius)],
            mass: mass,
            mode: .dynamic
        )
        body.material = PhysicsMaterialResource.generate(friction: friction, restitution: restitution)
        body.angularDamping = angularDamping
        body.linearDamping = linearDamping
        return body
    }
    
    func createKinematicBody(shapes: [ShapeResource], mass: Float) -> PhysicsBodyComponent {
        return PhysicsBodyComponent(
            shapes: shapes,
            mass: mass,
            mode: .kinematic
        )
    }
    
    func applyImpulse(to entity: Entity, linear: SIMD3<Float> = .zero, angular: SIMD3<Float> = .zero) {
        var motion = entity.components[PhysicsMotionComponent.self] ?? PhysicsMotionComponent()
        motion.linearVelocity += linear
        motion.angularVelocity += angular
        entity.components[PhysicsMotionComponent.self] = motion
    }
    
    func applyExplosionForce(to entities: [Entity], from center: SIMD3<Float>, force: Float, upwardBias: Float) {
        for entity in entities {
            guard entity.components[PhysicsBodyComponent.self] != nil else { continue }
            
            let entityPos = entity.position(relativeTo: nil)
            let direction = normalize(entityPos - center)
            let distance = simd_distance(entityPos, center)
            let forceMagnitude = force / max(distance, 0.5)
            
            let upwardDirection = normalize(direction + SIMD3<Float>(0, 0.5, 0))
            let impulse = upwardDirection * forceMagnitude + SIMD3<Float>(0, upwardBias, 0)
            
            let randomTorque = SIMD3<Float>(
                Float.random(in: -3...3),
                Float.random(in: -3...3),
                Float.random(in: -3...3)
            )
            
            applyImpulse(to: entity, linear: impulse, angular: randomTorque)
        }
    }
}


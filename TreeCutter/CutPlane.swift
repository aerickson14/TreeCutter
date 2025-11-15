import Foundation

struct CutPlane {
    let position: SIMD3<Float>
    let normal: SIMD3<Float>
    let angle: Float
    let entryPoint: SIMD3<Float>
    let exitPoint: SIMD3<Float>
}

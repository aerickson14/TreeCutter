import Foundation

struct CutAttempt {
    let entryPoint: SIMD3<Float>
    let entryTime: Date
    let entryNormal: SIMD3<Float>
    var isInsideTree: Bool
}

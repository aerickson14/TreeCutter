import RealityKit
import Foundation

struct GrowingComponent: Component {
    var baseHeight: Float
    var targetHeight: Float
    var baseY: Float
    var startHeight: Float
    var isGrowing: Bool = true
}


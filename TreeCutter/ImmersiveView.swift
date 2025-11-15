import SwiftUI
import RealityKit

struct ImmersiveView: View {
    @State private var viewModel = ImmersiveViewModel()

    var body: some View {
        RealityView { content in
            content.add(viewModel.rootEntity)
            viewModel.setupCollisionDetection(scene: content)
        }
        .task {
            await viewModel.setupScene()
            await viewModel.startUpdateLoop()
        }
    }
}

#Preview(immersionStyle: .mixed) {
    ImmersiveView()
}

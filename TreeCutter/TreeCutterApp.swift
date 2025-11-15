//
//  TreeCutterApp.swift
//  TreeCutter
//
//  Created by Andrew Erickson on 2025-11-14.
//

import SwiftUI

@main
struct TreeCutterApp: App {
    var body: some Scene {
        ImmersiveSpace(id: "Immersive") {
            ImmersiveView()
        }
        .immersionStyle(selection: .constant(.full), in: .full)
    }
}

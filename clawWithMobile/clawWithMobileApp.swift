//
//  clawWithMobileApp.swift
//  clawWithMobile
//
//  Created by zhyt on 2026/4/9.
//

import SwiftUI

@main
struct clawWithMobileApp: App {
    @State private var showSplash = true

    var body: some Scene {
        WindowGroup {
            ZStack {
                ContentView()

                if showSplash {
                    SplashVideoView {
                        withAnimation(.easeOut(duration: 0.35)) {
                            showSplash = false
                        }
                    }
                    .transition(.opacity)
                    .zIndex(100)
                }
            }
        }
    }
}

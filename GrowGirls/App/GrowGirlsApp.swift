//
//  GrowGirlsApp.swift
//  GrowGirls
//
//  Created by Kamil on 11/11/2026.
//

import SwiftUI

@main
struct GrowGirlsApp: App {
    @StateObject private var appState = AppState.shared

    var body: some Scene {
        WindowGroup {
            Group {
                if appState.isRestoringSession {
                    ProgressView("Checking your session…")
                } else if let error = appState.sessionError {
                    VStack(spacing: 16) {
                        Text("Couldn’t restore your session").font(.headline)
                        Text(error).multilineTextAlignment(.center)
                        Button("Try again") {
                            Task { await appState.restoreSession() }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding(24)
                } else if appState.accessToken != nil {
                    RootTabView()
                } else {
                    AuthView()
                }
            }
            .environmentObject(appState)
            .task { await appState.restoreSession() }
        }
    }
}

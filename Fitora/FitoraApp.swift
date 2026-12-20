//
//  FitoraApp.swift
//  Fitora
//
//  Created by user on 12/27/25.
//

import SwiftUI

@main
struct FitoraApp: App {
    /// The app's long-lived objects are created once, here, and handed to the
    /// views that need them. Tests create their own instead.
    @StateObject private var viewModel = FitoraViewModel()
    @StateObject private var restTimer = RestTimer()
    @StateObject private var catalog = ExerciseCatalog()

    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: viewModel)
                .environmentObject(restTimer)
                .environmentObject(catalog)
        }
    }
}

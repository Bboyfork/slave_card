//
//  ContentView.swift
//  SlaveCard
//

import SwiftUI

struct ContentView: View {
    @StateObject private var store = DeckStore()

    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("首页", systemImage: "square.stack.fill") }
            SettingsView()
                .tabItem { Label("设置", systemImage: "gearshape.fill") }
            ProfileView()
                .tabItem { Label("我的", systemImage: "person.fill") }
        }
        .environmentObject(store)
    }
}

#Preview {
    ContentView()
}

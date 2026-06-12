//
//  ContentView.swift
//  SlaveCard
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack {
            Image(systemName: "rectangle.portrait.on.rectangle.portrait.angled")
                .imageScale(.large)
                .foregroundStyle(.tint)
            Text("SlaveCard")
        }
        .padding()
    }
}

#Preview {
    ContentView()
}

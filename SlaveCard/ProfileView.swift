//
//  ProfileView.swift
//  SlaveCard
//

import SwiftUI

struct ProfileView: View {
    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Image(systemName: "person.crop.circle")
                    .font(.system(size: 72))
                    .foregroundStyle(.tint)
                Text("敬请期待")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
            .navigationTitle("我的")
        }
    }
}

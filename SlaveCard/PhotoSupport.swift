//
//  PhotoSupport.swift
//  SlaveCard
//

import Photos
import SwiftUI

#if canImport(UIKit)
import UIKit
typealias PlatformImage = UIImage
#else
import AppKit
typealias PlatformImage = NSImage
#endif

extension Image {
    init(platformImage: PlatformImage) {
        #if canImport(UIKit)
        self.init(uiImage: platformImage)
        #else
        self.init(nsImage: platformImage)
        #endif
    }
}

enum PhotoLoader {
    static func ensureAuthorization() async -> Bool {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        switch status {
        case .authorized, .limited:
            return true
        case .notDetermined:
            let new = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
            return new == .authorized || new == .limited
        default:
            return false
        }
    }

    /// 按 localIdentifier 读相册照片，读不到返回 nil（上层回退默认背景）
    static func loadImage(identifier: String, targetSize: CGSize) async -> PlatformImage? {
        guard await ensureAuthorization() else { return nil }
        let fetch = PHAsset.fetchAssets(withLocalIdentifiers: [identifier], options: nil)
        guard let asset = fetch.firstObject else { return nil }
        return await withCheckedContinuation { continuation in
            let options = PHImageRequestOptions()
            options.deliveryMode = .highQualityFormat
            options.isNetworkAccessAllowed = true
            PHImageManager.default().requestImage(
                for: asset,
                targetSize: targetSize,
                contentMode: .aspectFill,
                options: options
            ) { image, _ in
                continuation.resume(returning: image)
            }
        }
    }
}

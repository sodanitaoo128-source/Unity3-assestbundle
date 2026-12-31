import Foundation

struct UnityFSHeader {
    let signature: String
    let formatVersion: UInt32
    let unityVersion: String
    let unityRevision: String
    let size: Int64
    let compressedBlocksInfoSize: UInt32
    let uncompressedBlocksInfoSize: UInt32
    let flags: UInt32
    let blocksInfo: BlocksInfo
}

struct BlocksInfo {
    let uncompressedDataHash: Data
    let blocks: [BlockInfo]
    let nodes: [Node]
}

struct Node {
    let offset: Int64
    let size: Int64
    let flags: UInt32
    let path: String
}

enum UnityFSError: Error, LocalizedError {
    case badMagic
    case unsupportedVersion(UInt32)
    case truncated
    case badHeader

    var errorDescription: String? {
        switch self {
        case .badMagic:                  return "Not a Unity AssetBundle (missing UnityFS magic)"
        case .unsupportedVersion(let v): return "Unsupported bundle format version \(v)"
        case .truncated:                 return "Bundle is truncated"
        case .badHeader:                 return "Malformed bundle header"
        }
    }
}

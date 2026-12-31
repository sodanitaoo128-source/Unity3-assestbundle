import Foundation

enum BundleCompression: UInt32 {
    case none = 0
    case lzma = 1
    case lz4  = 2
    case lz4hc = 3
}

struct ParsedBundle {
    let header: UnityFSHeader
    let dataOffset: Int
    let compressed: Data
}

final class BundleReader {

    static func read(_ url: URL) throws -> ParsedBundle {
        let data = try Data(contentsOf: url)
        return try parse(data)
    }

    static func parse(_ data: Data) throws -> ParsedBundle {
        var cursor = 0
        func readBytes(_ n: Int) throws -> Data {
            guard cursor + n <= data.count else { throw UnityFSError.truncated }
            defer { cursor += n }
            return data[cursor..<cursor + n]
        }
        func readCString() throws -> String {
            let start = cursor
            while cursor < data.count, data[cursor] != 0 { cursor += 1 }
            guard cursor < data.count else { throw UnityFSError.badHeader }
            let s = String(decoding: data[start..<cursor], as: UTF8.self)
            cursor += 1
            return s
        }
        func readUInt32BE() throws -> UInt32 {
            let d = try readBytes(4)
            return d.withUnsafeBytes { $0.load(as: UInt32.self).bigEndian }
        }
        func readInt64BE() throws -> Int64 {
            let d = try readBytes(8)
            return Int64(bigEndian: d.withUnsafeBytes { $0.load(as: Int64.self) })
        }

        let signature = try readCString()
        guard signature == "UnityFS" else { throw UnityFSError.badMagic }

        let formatVersion = try readUInt32BE()
        guard formatVersion >= 6 && formatVersion <= 8 else {
            throw UnityFSError.unsupportedVersion(formatVersion)
        }

        let unityVersion  = try readCString()
        let unityRevision = try readCString()

        let size           = try readInt64BE()
        let compInfoSize   = try readUInt32BE()
        let uncompInfoSize = try readUInt32BE()
        let flags          = try readUInt32BE()

        let dataOffset = cursor

        let compInfoData = try readBytes(Int(compInfoSize))
        let compressionType = BundleCompression(rawValue: flags & 0x3F) ?? .none

        let blocksInfoRaw: Data
        switch compressionType {
        case .none:
            blocksInfoRaw = compInfoData
        case .lz4, .lz4hc:
            guard let d = LZ4.decompress(compInfoData, expectedSize: Int(uncompInfoSize)) else {
                throw UnityFSError.badHeader
            }
            blocksInfoRaw = d
        case .lzma:
            throw UnityFSError.badHeader
        }

        let info = try parseBlocksInfo(blocksInfoRaw)

        let header = UnityFSHeader(
            signature: signature,
            formatVersion: formatVersion,
            unityVersion: unityVersion,
            unityRevision: unityRevision,
            size: size,
            compressedBlocksInfoSize: compInfoSize,
            uncompressedBlocksInfoSize: uncompInfoSize,
            flags: flags,
            blocksInfo: info
        )
        return ParsedBundle(header: header, dataOffset: dataOffset, compressed: data)
    }

    private static func parseBlocksInfo(_ d: Data) throws -> BlocksInfo {
        var cursor = 0
        func readBytes(_ n: Int) throws -> Data {
            guard cursor + n <= d.count else { throw UnityFSError.truncated }
            defer { cursor += n }
            return d[cursor..<cursor + n]
        }
        func readUInt32BE() throws -> UInt32 {
            let b = try readBytes(4)
            return b.withUnsafeBytes { $0.load(as: UInt32.self).bigEndian }
        }
        func readInt64BE() throws -> Int64 {
            let b = try readBytes(8)
            return Int64(bigEndian: b.withUnsafeBytes { $0.load(as: Int64.self) })
        }
        func readCString() throws -> String {
            let start = cursor
            while cursor < d.count, d[cursor] != 0 { cursor += 1 }
            guard cursor < d.count else { throw UnityFSError.badHeader }
            let s = String(decoding: d[start..<cursor], as: UTF8.self)
            cursor += 1
            return s
        }

        let hash = try readBytes(16)
        let blockCount = Int(try readUInt32BE())
        var blocks: [BlockInfo] = []
        blocks.reserveCapacity(blockCount)
        for _ in 0..<blockCount {
            let u = try readUInt32BE()
            let c = try readUInt32BE()
            let f = UInt16(try readUInt32BE() >> 16)
            blocks.append(BlockInfo(uncompressed: u, compressed: c, flags: f))
        }

        let nodeCount = Int(try readUInt32BE())
        var nodes: [Node] = []
        nodes.reserveCapacity(nodeCount)
        for _ in 0..<nodeCount {
            let off   = try readInt64BE()
            let size  = try readInt64BE()
            let flags = try readUInt32BE()
            let path  = try readCString()
            nodes.append(Node(offset: off, size: size, flags: flags, path: path))
        }

        return BlocksInfo(uncompressedDataHash: hash, blocks: blocks, nodes: nodes)
    }
}

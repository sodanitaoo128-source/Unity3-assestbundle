import Foundation

enum BundleWriter {

    static func rewrite(_ parsed: ParsedBundle) throws -> Data {
        let header = parsed.header
        let dataOffset = parsed.dataOffset
        let info = header.blocksInfo

        let totalCompressed = info.blocks.reduce(0) { $0 + Int($1.compressed) }
        guard dataOffset + totalCompressed <= parsed.compressed.count else {
            throw UnityFSError.truncated
        }
        let packed = parsed.compressed[dataOffset..<dataOffset + totalCompressed]

        let blocksData = LZ4.decompressBlocks(packed, info: info)
        var payload = Data()
        for b in blocksData { payload.append(b) }

        let newBlocks: [BlockInfo] = [
            BlockInfo(uncompressed: UInt32(payload.count),
                      compressed:   UInt32(payload.count),
                      flags: 0)
        ]

        let blocksInfoRaw = buildBlocksInfo(
            hash: info.uncompressedDataHash,
            blocks: newBlocks,
            nodes: info.nodes
        )

        var out = Data()
        out.append("UnityFS".data(using: .utf8)!); out.append(0)
        Endian.appendUInt32BE(header.formatVersion, to: &out)
        out.append(header.unityVersion.data(using: .utf8)!); out.append(0)
        out.append(header.unityRevision.data(using: .utf8)!); out.append(0)

        let sizePos = out.count
        Endian.appendInt64BE(0, to: &out)

        Endian.appendUInt32BE(UInt32(blocksInfoRaw.count), to: &out)
        Endian.appendUInt32BE(UInt32(blocksInfoRaw.count), to: &out)
        Endian.appendUInt32BE(0, to: &out)

        out.append(blocksInfoRaw)
        out.append(payload)

        let finalSize = Int64(out.count)
        var sizeBE = finalSize.bigEndian
        withUnsafeBytes(of: &sizeBE) { out.replaceSubrange(sizePos..<sizePos + 8, with: $0) }

        return out
    }

    private static func buildBlocksInfo(
        hash: Data,
        blocks: [BlockInfo],
        nodes: [Node]
    ) -> Data {
        var d = Data()
        d.append(hash)
        Endian.appendUInt32BE(UInt32(blocks.count), to: &d)
        for b in blocks {
            Endian.appendUInt32BE(b.uncompressed, to: &d)
            Endian.appendUInt32BE(b.compressed,   to: &d)
            Endian.appendUInt32BE(UInt32(b.flags) << 16, to: &d)
        }
        Endian.appendUInt32BE(UInt32(nodes.count), to: &d)
        for n in nodes {
            Endian.appendInt64BE(n.offset, to: &d)
            Endian.appendInt64BE(n.size,   to: &d)
            Endian.appendUInt32BE(n.flags, to: &d)
            d.append(n.path.data(using: .utf8)!); d.append(0)
        }
        return d
    }
}

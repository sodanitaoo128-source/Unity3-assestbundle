import Foundation

struct BlockInfo {
    let uncompressed: UInt32
    let compressed: UInt32
    let flags: UInt16
}

enum LZ4 {
    /// Decompress an LZ4 *block* (not frame).
    static func decompress(_ src: Data, expectedSize: Int) -> Data? {
        var out = Data()
        out.reserveCapacity(expectedSize)
        let bytes = [UInt8](src)
        var i = 0
        while i < bytes.count {
            let token = bytes[i]; i += 1
            var litLen = Int(token >> 4)
            if litLen == 15 {
                while i < bytes.count {
                    let b = Int(bytes[i]); i += 1
                    litLen += b
                    if b != 255 { break }
                }
            }
            if i + litLen > bytes.count { return nil }
            out.append(contentsOf: bytes[i..<i+litLen])
            i += litLen

            if i >= bytes.count { break }
            guard i + 2 <= bytes.count else { return nil }
            let offset = Int(bytes[i]) | (Int(bytes[i + 1]) << 8)
            i += 2
            guard offset > 0, offset <= out.count else { return nil }

            var matchLen = Int(token & 0x0F)
            if matchLen == 15 {
                while i < bytes.count {
                    let b = Int(bytes[i]); i += 1
                    matchLen += b
                    if b != 255 { break }
                }
            }
            matchLen += 4

            let start = out.count - offset
            for j in 0..<matchLen {
                out.append(out[start + j])
            }
        }
        return out
    }

    static func decompressBlocks(_ packed: Data, info: [BlockInfo]) -> [Data] {
        var result: [Data] = []
        var cursor = 0
        for b in info {
            let chunk = packed[cursor..<cursor + Int(b.compressed)]
            cursor += Int(b.compressed)
            if b.compressed == b.uncompressed {
                result.append(chunk)
            } else {
                result.append(LZ4.decompress(chunk, expectedSize: Int(b.uncompressed)) ?? chunk)
            }
        }
        return result
    }
}

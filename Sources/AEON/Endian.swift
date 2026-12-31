import Foundation

enum Endian {
    static func appendUInt32BE(_ v: UInt32, to data: inout Data) {
        var x = v.bigEndian
        withUnsafeBytes(of: &x) { data.append(contentsOf: $0) }
    }
    static func appendInt64BE(_ v: Int64, to data: inout Data) {
        var x = v.bigEndian
        withUnsafeBytes(of: &x) { data.append(contentsOf: $0) }
    }
}

extension Data {
    subscript(r: Range<Int>) -> Data {
        get { subdata(in: r) }
        set { replaceSubrange(r, with: newValue) }
    }
}

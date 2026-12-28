public import Byte
import File_Cache
internal import NIST_FIPS_180
internal import Numeric

extension Instrument.Resonance {

    public struct Reader: Hashable, Sendable {
        let bytes: [Byte]
        public private(set) var offset = 0

        public init(bytes: [Byte]) {
            self.bytes = bytes
        }
    }
}

extension Instrument.Resonance.Reader {
    mutating func double() -> Double? { number().map(Double.init(bitPattern:)) }

    public mutating func number() -> UInt64? {
        guard bytes.count &- offset >= 8 else { return nil }
        var word: UInt64 = 0
        for index in (0..<8).reversed() { word = word << 8 | UInt64(bytes[offset &+ index].bitPattern) }
        offset &+= 8
        return word
    }

    public mutating func doubles() -> [Double]? {
        guard let count = number().flatMap({ Int(exactly: $0) }), count <= (bytes.count &- offset) / 8 else { return nil }
        var values: [Double] = []
        values.reserveCapacity(count)
        while values.count < count, let value = double() { values.append(value) }
        return values
    }
}

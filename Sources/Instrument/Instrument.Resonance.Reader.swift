public import Byte
import File_Cache
internal import NIST_FIPS_180_4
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
        guard offset + 8 <= bytes.count else { return nil }
        var word: UInt64 = 0
        for index in (0..<8).reversed() { word = word << 8 | UInt64(bytes[offset + index].bitPattern) }
        offset += 8
        return word
    }

    public mutating func doubles() -> [Double]? {
        guard let count = number(), count <= UInt64((bytes.count - offset) / 8) else { return nil }
        var values: [Double] = []
        values.reserveCapacity(Int(count))
        for _ in 0..<count {
            guard let value = double() else { return nil }
            values.append(value)
        }
        return values
    }
}

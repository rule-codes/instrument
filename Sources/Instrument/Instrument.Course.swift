extension Instrument {

    public struct Course: Hashable, Sendable {
        public var pitch: Pitch
        public var strings: [String]

        public init(_ pitch: Pitch, strings: [String]) {
            self.pitch = pitch
            self.strings = strings
        }
    }
}

extension Instrument.Course {
    static let single: [String] = [.init()]

    public init(_ pitch: Pitch) { self.init(pitch, strings: Self.single) }
}

extension Instrument {

    public struct Course: Hashable, Sendable {
        public var pitch: Pitch
        public var strings: [String]

        public init(_ pitch: Pitch, strings: [String] = [.init()]) {
            self.pitch = pitch
            self.strings = strings
        }
    }
}

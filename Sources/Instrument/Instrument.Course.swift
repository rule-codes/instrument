extension Instrument {

    /// One course: its pitch, and each of its strings as semitones above it and cents of detuning.
    public struct Course: Hashable, Sendable {
        public var pitch: Pitch
        public var strings: [String]

        public init(_ pitch: Pitch, strings: [String] = [.init()]) {
            self.pitch = pitch
            self.strings = strings
        }
    }
}

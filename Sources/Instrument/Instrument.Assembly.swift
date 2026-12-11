extension Instrument {
    public struct Assembly: Hashable, Sendable {
        public var bowl: Bowl?
        public var soundboard: Soundboard?
        public var bars: [Bars] = []
        public var rose: Rose?
        public var bridge: Bridge?
        public var courses: Courses?

        public init() {}
    }
}

extension Instrument {
    public struct Empty: Hashable, Sendable {
        public init() {}
    }
}

extension Instrument.Empty: Instrument.Part {
    public var body: Self { self }
    public func assemble(into assembly: inout Instrument.Assembly) {}
}

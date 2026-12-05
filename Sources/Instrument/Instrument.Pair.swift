extension Instrument {

    /// Two parts laid one after the other.
    public struct Pair<First: Instrument.Part, Second: Instrument.Part> {
        public var first: First
        public var second: Second

        public init(first: First, second: Second) {
            self.first = first
            self.second = second
        }
    }
}

extension Instrument.Pair: Instrument.Part {

    public var body: Never { fatalError("a pair lays its parts") }

    public func assemble(into assembly: inout Instrument.Assembly) {
        first.assemble(into: &assembly)
        second.assemble(into: &assembly)
    }
}

extension Instrument.Pair: Sendable where First: Sendable, Second: Sendable {}
extension Instrument.Pair: Equatable where First: Equatable, Second: Equatable {}
extension Instrument.Pair: Hashable where First: Hashable, Second: Hashable {}

public import Pair

extension Pair: Instrument.Part where First: Instrument.Part, Second: Instrument.Part {

    public var body: Instrument.Empty { Instrument.Empty() }

    public func assemble(into assembly: inout Instrument.Assembly) {
        first.assemble(into: &assembly)
        second.assemble(into: &assembly)
    }
}

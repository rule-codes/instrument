extension Instrument {
    public protocol Part {
        associatedtype Body: Instrument.Part
        @Instrument.Builder var body: Body { get }
        func assemble(into assembly: inout Instrument.Assembly)
    }
}

extension Instrument.Part {
    public func assemble(into assembly: inout Instrument.Assembly) { body.assemble(into: &assembly) }

    public var assembly: Instrument.Assembly {
        var assembly = Instrument.Assembly()
        assemble(into: &assembly)
        return assembly
    }
}

extension Never: Instrument.Part {
    public var body: Never { fatalError("a part with no body has none to read") }
    public func assemble(into assembly: inout Instrument.Assembly) {}
}

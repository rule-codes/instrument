extension Instrument {
    /// A part of an instrument, made of other parts as its `body`: a lute is a bowl, a soundboard, bars, a rose, a
    /// bridge and courses, and each of those is a part that lays itself into the `Assembly`.
    ///
    /// A part that is made of others leaves `assemble(into:)` alone and lays its body. A part that is not made of
    /// others has `Never` as its body and lays itself. Modifiers are methods that return the part changed.
    public protocol Part {
        associatedtype Body: Instrument.Part
        @Instrument.Builder var body: Body { get }
        /// Lays this part into `assembly`.
        func assemble(into assembly: inout Instrument.Assembly)
    }
}

extension Instrument.Part {
    public func assemble(into assembly: inout Instrument.Assembly) { body.assemble(into: &assembly) }

    /// The parts laid into an empty assembly.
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

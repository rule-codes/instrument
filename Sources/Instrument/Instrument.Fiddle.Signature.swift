extension Instrument.Fiddle {
    /// One resonance of the body below its dense row: frequency, quality factor, how strongly the bridge moves it
    /// against the others, and the area that breathes with it, in m². An area below zero breathes in where the
    /// others breathe out. The area is fitted, not measured on a body: it stands for the pressure a newton of pull
    /// across the top raises through the resonance, which is area × strength over the body's mass.
    struct Signature {
        let frequency: Double
        let sharpness: Double
        let strength: Double
        let area: Double
    }
}

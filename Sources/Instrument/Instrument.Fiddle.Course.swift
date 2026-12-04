extension Instrument.Fiddle {
    struct Course {
        let pitch: Pitch
        /// The pull, in newtons.
        let tension: Double
        /// The outer diameter the air flows round, in metres.
        let diameter: Double
        /// Bending stiffness, in N m².
        let stiffness: Double
        /// A plain steel string loses and twists as steel; the others have a synthetic core, lose as nylon and
        /// twist as a wound string.
        let steel: Bool
    }
}

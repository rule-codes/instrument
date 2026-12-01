extension Instrument {
    /// How an instrument's open strings lose their ringing.
    public enum Ringing: Hashable, Sendable {
        /// From physics: the air the string drags and friction inside its material, each value from the literature
        /// (`Acoustics.String.Losses`).
        case physical
        /// Two ring times fitted to recordings. The behaviour before physical losses; kept as the default only until
        /// those are heard and approved, then deleted with `Ring`.
        case fitted(Ring)
    }
}

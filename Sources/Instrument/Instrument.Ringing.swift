extension Instrument {
    public enum Ringing: Hashable, Sendable {
        case physical
        case fitted(Ring)
    }
}

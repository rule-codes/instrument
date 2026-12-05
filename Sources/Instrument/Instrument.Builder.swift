extension Instrument {
    /// Writes a part's body as its parts in order, one to a line.
    @resultBuilder
    public enum Builder {
        public static func buildPartialBlock<First: Instrument.Part>(first: First) -> First { first }

        public static func buildPartialBlock<Accumulated: Instrument.Part, Next: Instrument.Part>(
            accumulated: Accumulated,
            next: Next
        ) -> Instrument.Pair<Accumulated, Next> {
            Instrument.Pair(first: accumulated, second: next)
        }
    }
}

public import Pair

extension Instrument {
    @resultBuilder
    public enum Builder {
        public static func buildPartialBlock<First: Instrument.Part>(first: First) -> First { first }

        public static func buildPartialBlock<Accumulated: Instrument.Part, Next: Instrument.Part>(
            accumulated: Accumulated,
            next: Next
        ) -> Pair<Accumulated, Next> {
            Pair(accumulated, next)
        }
    }
}

extension Instrument {
    /// What something touching a string takes from it: loss against pressing, grip against sliding, and the creep a
    /// held grip still allows.
    public struct Loss: Hashable, Sendable {
        /// Loss against pressing, as Hunt and Crossley's: the push grows by this times the speed of pressing.
        public var damping: Slowness.Value<Double>
        public var friction: Friction.Value<Double>
        public var creep: Velocity.Value<Double>

        public init(damping: Slowness.Value<Double>, friction: Friction.Value<Double>, creep: Velocity.Value<Double>) {
            self.damping = damping
            self.friction = friction
            self.creep = creep
        }
    }
}

extension Instrument.Loss {
    /// Skin sliding on a string: 0.96, the mean of the eight friction coefficients Chadefaux, Le Carrou and Fabre
    /// (2013, "A model of harp plucking", J. Acoust. Soc. Am. 133(4), Table II) found for a harpist's finger
    /// slipping off a harp string, which range from 0.87 to 0.99.
    public static var skin: Friction.Value<Double> { Friction.amount(0.96) }
}

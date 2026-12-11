extension Instrument {
    public struct Loss: Hashable, Sendable {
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
    public static var skin: Friction.Value<Double> { Friction.amount(0.96) }
}

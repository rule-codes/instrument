#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Instrument
    import Testing

    extension Allocations {
        @Test
        func `Instrument.Bars.assemble(into:) appends to the assembly's bars`() {
            Self.record("Instrument.Bars.assemble(into:)", expected: 1) {
                var assembly = Instrument.Assembly()
                Instrument.Bars().assemble(into: &assembly)
                Benchmark.consume(assembly)
            }
        }

        @Test
        func `Instrument.Part.assembly collects the parts`() {
            Self.record("Instrument.Part.assembly", expected: 1) {
                Benchmark.consume(Instrument.Bars().assembly)
            }
        }

        @Test
        func `Instrument.Lute.resonance() solves the body's modes`() {
            Self.record("Instrument.Lute.resonance()", expected: 6_080_000) {
                do throws(Instrument.Error) {
                    Benchmark.consume(try Instrument.Lute().resonance(in: nil))
                } catch {}
            }
        }
    }
#endif

#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Instrument
    import Pair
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
        func `Instrument.Resonance.cache holds its directory's path and its ledger`() {
            Self.record("Instrument.Resonance.cache", expected: 3) { Benchmark.consume(Instrument.Resonance.cache) }
        }

        @Test
        func `Instrument.Resonance refuses an empty assembly and makes no key without a cache`() {
            Self.record("Instrument.Resonance.init(_:cells:count:loss:cache:)", expected: 0) {
                do throws(Instrument.Error) {
                    Benchmark.consume(try Instrument.Resonance(Instrument.Assembly(), cells: 1, count: 1, loss: 0.01, cache: nil))
                } catch {}
            }
        }

        @Test
        func `Pair.assemble(into:) appends the bars of a part to the assembly's bars`() {
            Self.record("Pair.assemble(into:)", expected: 1) {
                var assembly = Instrument.Assembly()
                Pair(Instrument.Bars(), Instrument.Rose()).assemble(into: &assembly)
                Benchmark.consume(assembly)
            }
        }

        @Test
        func `Instrument.Lute.resonance(in:) solves the body's modes`() {
            Self.record("Instrument.Lute.resonance(in:)", expected: 6_080_000) {
                do throws(Instrument.Error) {
                    Benchmark.consume(try Instrument.Lute().resonance(in: nil))
                } catch {}
            }
        }
    }
#endif

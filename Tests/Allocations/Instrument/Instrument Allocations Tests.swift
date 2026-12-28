#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Instrument
    import Instrument_Kettledrum
    import Pair
    import Pitch
    import Testing

    private struct Seeded: RandomNumberGenerator {
        var state: UInt64 = 7

        mutating func next() -> UInt64 {
            state &+= 0x9e37_79b9_7f4a_7c15
            var word = state
            word = (word ^ (word >> 30)) &* 0xbf58_476d_1ce4_e5b9
            word = (word ^ (word >> 27)) &* 0x94d0_49bb_1331_11eb
            return word ^ (word >> 31)
        }
    }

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
            Self.record("Instrument.Resonance.init(_:cells:count:loss:air:cache:)", expected: 0) {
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
        func `Instrument.Violin.string(_:every:tuned:) allocates`() {
            // CEILING: The string fits its loss model and sizes its buffers, all inside rule-codes/acoustics.
            Self.record("Instrument.Violin.string(_:every:tuned:)", expected: 1_548) {
                Benchmark.consume(Instrument.Violin().string(0, every: 0x1p-16))
            }
        }

        @Test
        func `Instrument.Violin.body(heard:in:using:) allocates`() {
            // CEILING: The result: each mode holds its own driven and heard arrays, and the list grows to a drawn length.
            Self.record("Instrument.Violin.body(heard:in:using:)", expected: 485) {
                var generator = Seeded()
                Benchmark.consume(Instrument.Violin().body(heard: 1, using: &generator))
            }
        }

        @Test
        func `Instrument.Violin.sounding(heard:every:tuned:in:using:) allocates`() {
            // CEILING: The result: the strings, the list of them and the body's resonator with its modes.
            Self.record("Instrument.Violin.sounding(heard:every:tuned:in:using:)", expected: 3_698) {
                var generator = Seeded()
                Benchmark.consume(Instrument.Violin().sounding(heard: 1, every: 0x1p-16, using: &generator))
            }
        }

        @Test
        func `Instrument.Cello.string(_:every:tuned:) allocates`() {
            // CEILING: The string fits its loss model and sizes its buffers, all inside rule-codes/acoustics.
            Self.record("Instrument.Cello.string(_:every:tuned:)", expected: 2_289) {
                Benchmark.consume(Instrument.Cello().string(0, every: 0x1p-16))
            }
        }

        @Test
        func `Instrument.Cello.body(heard:in:using:) allocates`() {
            // CEILING: The result: each mode holds its own driven and heard arrays, and the list grows to a drawn length.
            Self.record("Instrument.Cello.body(heard:in:using:)", expected: 594) {
                var generator = Seeded()
                Benchmark.consume(Instrument.Cello().body(heard: 1, using: &generator))
            }
        }

        @Test
        func `Instrument.Cello.sounding(heard:every:tuned:in:using:) allocates`() {
            // CEILING: The result: the strings, the list of them and the body's resonator with its modes.
            Self.record("Instrument.Cello.sounding(heard:every:tuned:in:using:)", expected: 6_539) {
                var generator = Seeded()
                Benchmark.consume(Instrument.Cello().sounding(heard: 1, every: 0x1p-16, using: &generator))
            }
        }

        @Test
        func `Instrument.Contrabass.string(_:every:) allocates`() {
            // CEILING: The string's own buffers, made by rule-codes/acoustics.
            Self.record("Instrument.Contrabass.string(_:every:)", expected: 3) {
                do throws(Instrument.Error) {
                    Benchmark.consume(try Instrument.Contrabass().string(0, every: 0x1p-16))
                } catch {
                    Issue.record(error)
                }
            }
        }

        @Test
        func `Instrument.Contrabass.body(heard:in:using:) allocates`() {
            // CEILING: The result: each mode holds its own driven and heard arrays, and the list grows to a drawn length.
            Self.record("Instrument.Contrabass.body(heard:in:using:)", expected: 754) {
                var generator = Seeded()
                Benchmark.consume(Instrument.Contrabass().body(heard: 1, using: &generator))
            }
        }

        @Test
        func `Instrument.Contrabass.sounding(heard:every:in:using:) allocates`() {
            // CEILING: The result: the strings, the list of them and the body's resonator with its modes.
            Self.record("Instrument.Contrabass.sounding(heard:every:in:using:)", expected: 788) {
                var generator = Seeded()
                do throws(Instrument.Error) {
                    Benchmark.consume(try Instrument.Contrabass().sounding(heard: 1, every: 0x1p-16, using: &generator))
                } catch {
                    Issue.record(error)
                }
            }
        }

        @Test
        func `Instrument.Lute.string(_:every:tuned:) allocates`() {
            // CEILING: The string's own buffers, made by rule-codes/acoustics.
            Self.record("Instrument.Lute.string(_:every:tuned:)", expected: 3) {
                do throws(Instrument.Error) {
                    Benchmark.consume(try Instrument.Lute().string(0, every: 0x1p-16))
                } catch {
                    Issue.record(error)
                }
            }
        }

        @Test
        func `Instrument.Lute.resonance(in:air:) allocates`() {
            // CEILING: The solve of a small body: its mesh, shell, cavity and coupling are each built from arrays.
            Self.record("Instrument.Lute.resonance(in:air:)", expected: 76_505) {
                do throws(Instrument.Error) {
                    Benchmark.consume(try Instrument.Lute(cells: 3, count: 8).resonance(in: nil))
                } catch {
                    Issue.record(error)
                }
            }
        }

        @Test
        func `Instrument.Lute.sounding(on:heard:every:tuned:) allocates`() throws {
            let lute = Instrument.Lute(cells: 3, count: 8)
            let resonance = try lute.resonance(in: nil)
            // CEILING: The result: the strings, the list of them and the body's resonator with its modes.
            Self.record("Instrument.Lute.sounding(on:heard:every:tuned:)", expected: 545) {
                do throws(Instrument.Error) {
                    Benchmark.consume(try lute.sounding(on: resonance, every: 0x1p-16))
                } catch {
                    Issue.record(error)
                }
            }
        }

        @Test
        func `Instrument.Resonance.resonator(strung:heard:every:) allocates`() throws {
            let lute = Instrument.Lute(cells: 3, count: 8)
            let resonance = try lute.resonance(in: nil)
            // CEILING: The result: a resonator whose modes hold their own driven and heard arrays.
            Self.record("Instrument.Resonance.resonator(strung:heard:every:)", expected: 493) {
                do throws(Instrument.Error) {
                    Benchmark.consume(try resonance.resonator(strung: [0, 1], heard: Instrument.Lute.listener, every: 0x1p-16))
                } catch {
                    Issue.record(error)
                }
            }
        }

        @Test
        func `Instrument.Resonance.radiated(toward:) allocates`() throws {
            let lute = Instrument.Lute(cells: 3, count: 8)
            let resonance = try lute.resonance(in: nil)
            // CEILING: The result and the sum over the coupling's modes in rule-codes/acoustics.
            Self.record("Instrument.Resonance.radiated(toward:)", expected: 448) {
                do throws(Instrument.Error) {
                    Benchmark.consume(try resonance.radiated(toward: Instrument.Lute.listener))
                } catch {
                    Issue.record(error)
                }
            }
        }

        @Test
        func `Instrument.Kettledrum.frequency(of:in:) makes no allocation`() throws {
            let drum = Instrument.Kettledrum(sounding: 138.6, radius: 0.32)
            let mode = try #require(drum.head.modes(below: 1_000, in: .room).first)
            Self.record("Instrument.Kettledrum.frequency(of:in:)", expected: 0) { Benchmark.consume(drum.frequency(of: mode)) }
        }

        @Test
        func `Instrument.Kettledrum.decay(of:in:) makes no allocation`() throws {
            let drum = Instrument.Kettledrum(sounding: 138.6, radius: 0.32)
            let mode = try #require(drum.head.modes(below: 1_000, in: .room).first)
            Self.record("Instrument.Kettledrum.decay(of:in:)", expected: 0) { Benchmark.consume(drum.decay(of: mode)) }
        }

        @Test
        func `Instrument.Kettledrum.resonator(heard:below:every:in:using:) allocates`() {
            // CEILING: The result: a resonator of the head's modes, each with its own heard array.
            Self.record("Instrument.Kettledrum.resonator(heard:below:every:in:using:)", expected: 189) {
                var generator = Seeded()
                Benchmark.consume(
                    Instrument.Kettledrum(sounding: 138.6, radius: 0.32)
                        .resonator(heard: Instrument.Lute.listener, below: 1_000, every: 0x1p-16, using: &generator)
                )
            }
        }

        @Test
        func `Instrument.Course.init(_:) makes no allocation`() {
            Self.record("Instrument.Course.init(_:)", expected: 0) {
                Benchmark.consume(Instrument.Course(Pitch(.g, octave: 2)))
            }
        }

        @Test
        func `Instrument.Course.init(_:strings:) makes no allocation`() {
            let strings = Instrument.Course(Pitch(.g, octave: 2)).strings
            Self.record("Instrument.Course.init(_:strings:)", expected: 0) {
                Benchmark.consume(Instrument.Course(Pitch(.g, octave: 2), strings: strings))
            }
        }

        @Test
        func `Instrument.Courses.init(_:tension:) makes no allocation`() {
            Self.record("Instrument.Courses.init(_:tension:)", expected: 0) {
                Benchmark.consume(Instrument.Courses(Instrument.Lute.inG.courses, tension: 29))
            }
        }

        @Test
        func `Instrument.Courses.assemble(into:) makes no allocation`() {
            Self.record("Instrument.Courses.assemble(into:)", expected: 0) {
                var assembly = Instrument.Assembly()
                Instrument.Lute.inG.assemble(into: &assembly)
                Benchmark.consume(assembly)
            }
        }
    }
#endif

import Instrument
import Instrument_Test_Support
import Testing

@Suite struct `Instrument.Laws Tests` {
    static let interval = Time.Duration.seconds(1 / 96_000.0)

    @Test func `The violin and the cello tune their open strings and stop them in order`() {
        let violin = Instrument.Violin()
        let cello = Instrument.Cello()
        #expect(Instrument.Laws.tunes(violin, every: Self.interval))
        #expect(Instrument.Laws.tunes(cello, every: Self.interval))
        #expect(Instrument.Laws.stops(violin))
        #expect(Instrument.Laws.stops(cello))
    }

    @Test func `A lute and each of its parts only add to an assembly`() {
        let lute = Instrument.Lute()
        var held = lute.assembly
        held.rose = .init(at: 0.5)
        #expect(Instrument.Laws.adds(lute, to: .init()))
        #expect(Instrument.Laws.adds(lute.bars, to: held))
        #expect(Instrument.Laws.adds(lute.bridge, to: held))
        #expect(Instrument.Laws.adds(Instrument.Empty(), to: held))
    }
}

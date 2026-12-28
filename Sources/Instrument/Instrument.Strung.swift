extension Instrument {
    struct Strung<Element: Sendable>: Sendable {
        let all: [Element]
        let last: Element

        init(_ lower: [Element], last: Element) {
            self.all = lower + [last]
            self.last = last
        }
    }
}

extension Instrument.Strung {
    subscript(string: Cardinal) -> Element { all.dropFirst(string).first ?? last }
}

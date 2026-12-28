# instrument

Use this package when you want a musical instrument as a thing that vibrates, built from acoustics and the measurements it rests on, and stepped a sample at a time.

Class: composition.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/instrument", branch: "main")`
- `.product(name: "Instrument", package: "instrument")`
- `.product(name: "Instrument Kettledrum", package: "instrument")`
- `.product(name: "Instrument Trumpet", package: "instrument")`

Module `Async` here has the same name as the one of vapor/core; to use both, write:

`.product(name: "Async", package: "core", moduleAliases: ["Async": "VaporAsync"])`

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Path` here has the same name as the one of mxcl/path.swift; to use both, write:

`.product(name: "Path", package: "path.swift", moduleAliases: ["Path": "MXPath"])`

Module `Path` here has the same name as the one of mxcl/swift-sh, and no alias is known to build both into one app.

Module `Storage` here has the same name as the one of supabase/supabase-swift; to use both, write:

`.product(name: "Storage", package: "supabase-swift", moduleAliases: ["Storage": "SupabaseStorage"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

Module `XML` here has the same name as the one of apple/swift-mmio, and no alias is known to build both into one app.

## Products

- `Instrument` (library)
- `Instrument Kettledrum` (library)
- `Instrument Trumpet` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Instrument

- `Instrument` (enum)
- `Instrument.Assembly` (struct)
- `Instrument.Bars` (struct)
- `Instrument.Bowed` (protocol)
- `Instrument.Bowl` (struct)
- `Instrument.Bridge` (struct)
- `Instrument.Builder` (enum)
- `Instrument.Cello` (struct)
- `Instrument.Contrabass` (struct)
- `Instrument.Course` (struct)
- `Instrument.Course.String` (struct)
- `Instrument.Courses` (struct)
- `Instrument.Empty` (struct)
- `Instrument.Error` (enum)
- `Instrument.Loss` (struct)
- `Instrument.Lute` (struct)
- `Instrument.Part` (protocol)
- `Instrument.Resonance` (struct)
- `Instrument.Resonance.Mode` (struct)
- `Instrument.Resonance.Reader` (struct)
- `Instrument.Ring` (struct)
- `Instrument.Ringing` (enum)
- `Instrument.Rose` (struct)
- `Instrument.Soundboard` (struct)
- `Instrument.Violin` (struct)
- `Instrument.Wood` (typealias)

### Instrument_Kettledrum

- `Instrument.Kettledrum` (struct)

### Instrument_Trumpet

- `Instrument.Trumpet` (struct)
- `Instrument.Trumpet.Embouchure` (struct)
- `Instrument.Trumpet.Fingering` (struct)
- `Instrument.Trumpet.Sounding` (struct)

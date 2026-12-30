# CoreOffice-XMLCoder

A fork of [CoreOffice/XMLCoder](https://github.com/CoreOffice/XMLCoder) 0.18.2: its API over rule.codes' packages. Not affiliated with CoreOffice.

The original is the work of CoreOffice, under the MIT licence, and is available at the link above. Its code in this fork keeps that licence and its notice (`LICENSE-MIT`). rule.codes' own code is under the AGPL 3.0 only, so the package as a whole is under the AGPL 3.0 (`LICENSE`), or under the [commercial licence](https://rule.codes/licence), which is not on sale yet.

The API of [XMLCoder](https://github.com/CoreOffice/XMLCoder) 0.18.2, over rule.codes.

Code that is written against XMLCoder builds against this package when its manifest changes the lines below. The module is still `XMLCoder`.

| What XMLCoder does | What gives it here |
|---|---|
| Reading a document into the tree that `XMLDecoder` decodes from | [w3c-xml](https://github.com/rule-codes/w3c-xml), rule.codes' reader of XML 1.0 |
| The same for a document that is not well-formed, with the error that names its place; one whose document type holds declarations; one in UTF-16; one of 10 MB or more; and a text that Foundation reads in a way of its own, such as a carriage return in a CDATA section, or white space alone between two references while values are trimmed | Foundation's `XMLParser`, as in XMLCoder |
| `XMLDecoder`, `XMLEncoder`, their strategies and containers, the property wrappers, and writing a document with the characters that you choose to escape | XMLCoder's code |

```swift
// XMLCoder's package
.package(url: "https://github.com/CoreOffice/XMLCoder.git", from: "0.18.2")
.product(name: "XMLCoder", package: "XMLCoder")

// This fork
.package(url: "https://github.com/rule-forks/CoreOffice-XMLCoder", branch: "main")
.product(name: "XMLCoder", package: "CoreOffice-XMLCoder")
```

On Apple platforms the manifest also declares at least version 27 for each platform it builds for, because this package does:

```swift
platforms: [.macOS("27.0"), .iOS("27.0")]
```

SwiftPM names a package by the last part of its URL, so the `package:` name changes in every product the manifest takes from it. A target that takes XMLCoder by the name `"XMLCoder"` alone also changes to `.product(…)` as above.

Where another dependency still takes the original, the root package also sets a mirror, with the original's URL exactly as that dependency writes it, `.git` included:

```sh
swift package config set-mirror --original https://github.com/CoreOffice/XMLCoder.git --mirror https://github.com/rule-forks/CoreOffice-XMLCoder
```

This works for a dependency that writes `.product(name: "XMLCoder", package: "XMLCoder")`. It does not work for one that writes `"XMLCoder"` alone, because SwiftPM then finds no package of that name. Without a mirror SwiftPM refuses two packages with the same module.

On Apple platforms a mirror helps only where the package that takes the original declares version 27 too: SwiftPM refuses a package that depends on one with a higher minimum version than its own. Most libraries declare a lower one, and such a library needs a fork of its own before it can stand beside this one there. Linux has no such limit.

Name the branch `main`: there are no version tags until rule.codes' packages have theirs. It builds with Swift 6.4 for Linux and for macOS, iOS, tvOS, watchOS and visionOS 27.

One of XMLCoder's own tests, `URLBoxTests.testInvalidValues`, fails on Linux and on macOS, here and in the untouched 0.18.2 alike: it expects `URL` to refuse a text that Foundation accepts.

No rule.codes package depends on this one.

## Notice

The names, the tests and the code of XMLCoder are Shawn Moore's and the XMLCoder contributors', under the MIT licence in `LICENSE-MIT`. Each file that comes from XMLCoder keeps its header.

## License

- rule.codes' own code: the AGPL 3.0 only (`LICENSE`), or the [commercial licence](https://rule.codes/licence), which is not on sale yet.
- The original's code: the MIT licence (`LICENSE-MIT`).

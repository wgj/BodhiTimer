# Original asset sources

This directory contains the original artwork, recordings, and fonts used by the iPhone port. It contains no Android application code. The files retain their upstream paths and bytes.

Source: [yuttadhammo/BodhiTimer](https://github.com/yuttadhammo/BodhiTimer), revision [`bf90509d68746f8e0baebddc6189534ac69f81ef`](https://github.com/yuttadhammo/BodhiTimer/tree/bf90509d68746f8e0baebddc6189534ac69f81ef).

- `app/src/main/res/` holds the 26 conversion inputs: eight XML vectors, one PNG, two fonts, and fifteen Ogg recordings.
- `image-sources/` holds the original editable GIMP XCF artwork and its upstream PNG exports.
- [manifest.json](manifest.json) records the source revision and SHA-256 hash of each preserved file.
- [LICENSE](LICENSE) preserves the upstream GPL text. See the [asset credits](../BodhiTimer/Resources/AssetCredits.md) and [bundled license texts](../BodhiTimer/Resources/Licenses) for copyright notices and the separate font and recording terms.

Converted app resources remain in `BodhiTimer/Resources/`. These source files are outside the app target and are not bundled into the iPhone app.

The conversion script requires a Git checkout at the pinned upstream revision. This directory is a source archive, not that checkout. Follow the [asset rebuilding instructions](../docs/app-store/SOURCE_RELEASE.md) to reproduce the conversions.

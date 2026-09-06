# Source for the iPhone release

The default `main` branch contains the native iPhone project at the repository root. Its first commit has no parents and shares no Git ancestry with the Kotlin project. The app retains the original project's artwork, sounds, fonts, notices, and license terms.

## Build the iPhone app

Open `BodhiTimer.xcodeproj` with Xcode 26 or later. Select the BodhiTimer scheme. Use an iPhone simulator, or choose your own signing team for a device build. See the [README](../../README.md) for build and test commands.

## Original and editable assets

The iPhone assets were derived from upstream commit `bf90509d68746f8e0baebddc6189534ac69f81ef`. All 26 distinct inputs named in [AssetProvenance.json](../../BodhiTimer/Resources/AssetProvenance.json) are preserved under [asset-sources](../../asset-sources/README.md), with their original relative paths. Their SHA-256 hashes were checked against the provenance file. The upstream editable `image-sources/*.xcf` files and PNG exports are also preserved there.

The original Kotlin application and complete upstream history remain on the historical `master` branch. They are not part of `main`'s history or app source tree.

## Rebuild the converted assets

From the root of an iPhone checkout, create a separate clone for the pinned upstream source:

```sh
git clone --no-checkout https://github.com/yuttadhammo/BodhiTimer.git ../BodhiTimer-asset-source
git -C ../BodhiTimer-asset-source checkout --detach bf90509d68746f8e0baebddc6189534ac69f81ef
python3 -m venv .venv-assets
.venv-assets/bin/python -m pip install cairosvg fonttools pillow
.venv-assets/bin/python scripts/prepare-upstream-assets.py ../BodhiTimer-asset-source
```

Install FFmpeg and FFprobe before running the converter. CairoSVG also needs its system Cairo library. Exact dependency versions are not pinned, so rebuilt files may have binary metadata differences even when artwork and audio content match.

The converter checks the input Git revision and refuses a different revision. Pass the separate pinned checkout, not `main` or the copied `asset-sources/` directory. Existing converted files are replaced in place; unrelated resources remain.

## Submitted version 1.0.0 (1)

Version `1.0.0`, build `1`, bundle identifier `io.wgj.bodhitimer`, was submitted to App Review on September 5, 2026. Submission does not mean approval or App Store availability.

Its immutable source tag is [`ios-v1.0.0-build1`](https://github.com/wgj/BodhiTimer/tree/ios-v1.0.0-build1), at commit `9961f1cb572ff3ad1d83c7e764fc38172cd6b9b7`. That historical snapshot has the iPhone project under `ios/` and the original Android project at the root. The `main` branch moves the same app code and resources to the root; the repository cleanup does not change the submitted binary.

Keep that tag and `master` unchanged. Build 1 and its submitted listing still use the public [privacy policy](https://github.com/wgj/BodhiTimer/blob/master/ios/PRIVACY.md) and [support page](https://github.com/wgj/BodhiTimer/blob/master/ios/docs/app-store/support.md) at those paths. Future releases can use root-level URLs once their app and store metadata are updated together.

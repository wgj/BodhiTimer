# Source for the iPhone release

The public repository keeps the original Android project at its root and the complete iPhone project in `ios/`. The original XML vectors, audio, fonts, and editable artwork remain in the repository. In particular, `image-sources/*.xcf` contains the upstream editable leaf artwork.

The iPhone assets were derived from upstream commit `bf90509d68746f8e0baebddc6189534ac69f81ef`. Each of the 26 distinct asset inputs in `BodhiTimer/Resources/AssetProvenance.json` was checked against that public revision; all SHA-256 hashes matched.

## Build the iPhone app

Open `ios/BodhiTimer.xcodeproj` with Xcode 26 or later. Select the BodhiTimer scheme. Use an iPhone simulator, or choose your own signing team for a device build. See `ios/README.md` for the build and test commands.

## Rebuild the converted assets

From the root of the combined public repository, create a separate checkout at the pinned revision:

```sh
git worktree add --detach ../BodhiTimer-asset-source bf90509d68746f8e0baebddc6189534ac69f81ef
cd ios
python3 -m venv .venv-assets
.venv-assets/bin/python -m pip install cairosvg fonttools pillow
.venv-assets/bin/python scripts/prepare-upstream-assets.py ../../BodhiTimer-asset-source
```

Install FFmpeg and FFprobe before running the converter. CairoSVG also needs its system Cairo library. The converter documents these dependencies; exact dependency versions are not pinned. Rebuilding may therefore produce binary metadata differences even when the artwork and audio content match.

The converter checks the input Git revision and refuses a different revision. Do not pass the combined repository after the iPhone source commit, because its HEAD is newer than the asset source revision. Existing converted asset files are replaced in place; unrelated resources remain.

## Release identity

The App Store release is version `1.0.0`, build `1`, with bundle identifier `io.wgj.bodhitimer`. Preserve the source revision and the final archive for that build. The intended immutable source tag is `ios-v1.0.0-build1`.

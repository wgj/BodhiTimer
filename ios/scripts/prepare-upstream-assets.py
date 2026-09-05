#!/usr/bin/env python3
"""Port BodhiTimer's existing Android assets without redrawing the artwork.

Usage: python scripts/prepare-upstream-assets.py /path/to/BodhiTimer
Requires: Python 3, cairosvg, fonttools, pillow; ffmpeg and ffprobe on PATH.
The input must be the pinned upstream commit. Existing generated resources are
replaced in place; unrelated resources are retained. No network is used.
"""

from __future__ import annotations

import argparse
import hashlib
import io
import json
from pathlib import Path
import re
import shutil
import subprocess
import xml.etree.ElementTree as ET

import cairosvg
from fontTools.ttLib import TTFont
from PIL import Image

UPSTREAM_COMMIT = "bf90509d68746f8e0baebddc6189534ac69f81ef"
ANDROID = "{http://schemas.android.com/apk/res/android}"
SVG = "http://www.w3.org/2000/svg"
ET.register_namespace("", SVG)


def svg_element(tag: str, attributes: dict | None = None) -> ET.Element:
    return ET.Element(f"{{{SVG}}}{tag}", attributes or {})


def android(element: ET.Element, name: str, default: str = "") -> str:
    return element.get(f"{ANDROID}{name}", default)


def color(value: str) -> tuple[str, float]:
    """Convert Android #AARRGGBB (and #ARGB) to SVG RGB and alpha."""
    if re.fullmatch(r"#[0-9a-fA-F]{8}", value):
        return f"#{value[3:]}", int(value[1:3], 16) / 255
    if re.fullmatch(r"#[0-9a-fA-F]{4}", value):
        return "#" + "".join(c * 2 for c in value[2:]), int(value[1] * 2, 16) / 255
    return value, 1.0


class VectorConverter:
    """Preserve the paths, fills, alpha, group transforms, and gradients."""

    def __init__(self) -> None:
        self.defs = svg_element("defs")
        self.gradient_count = 0

    def children(self, source: ET.Element, target: ET.Element) -> None:
        for element in source:
            tag = element.tag.rsplit("}", 1)[-1]
            if tag == "group":
                pivot_x, pivot_y = android(element, "pivotX", "0"), android(element, "pivotY", "0")
                group = svg_element("g", {"transform": " ".join([
                    f"translate({android(element, 'translateX', '0')} {android(element, 'translateY', '0')})",
                    f"translate({pivot_x} {pivot_y})",
                    f"rotate({android(element, 'rotation', '0')})",
                    f"scale({android(element, 'scaleX', '1')} {android(element, 'scaleY', '1')})",
                    f"translate({-float(pivot_x)} {-float(pivot_y)})",
                ])})
                self.children(element, group)
                target.append(group)
            elif tag == "path":
                path = svg_element("path", {"d": android(element, "pathData")})
                path.set("fill-rule", "evenodd" if android(element, "fillType") == "evenOdd" else "nonzero")
                for kind in ("fill", "stroke"):
                    value = android(element, f"{kind}Color", "#00000000")
                    rgb, alpha = color(value)
                    path.set(kind, rgb)
                    path.set(f"{kind}-opacity", str(alpha * float(android(element, f"{kind}Alpha", "1"))))
                # VectorDrawable defaults to zero stroke width, unlike SVG.
                path.set("stroke-width", android(element, "strokeWidth", "0"))
                path.set("stroke-linecap", android(element, "strokeLineCap", "butt"))
                path.set("stroke-linejoin", android(element, "strokeLineJoin", "miter"))
                path.set("stroke-miterlimit", android(element, "strokeMiterLimit", "4"))
                for gradient in element.iter("gradient"):
                    if android(gradient, "type", "linear") != "linear":
                        raise ValueError("Only the upstream linear gradient is supported")
                    self.gradient_count += 1
                    identifier = f"gradient{self.gradient_count}"
                    grad = svg_element("linearGradient", {
                        "id": identifier, "gradientUnits": "userSpaceOnUse",
                        "x1": android(gradient, "startX"), "y1": android(gradient, "startY"),
                        "x2": android(gradient, "endX"), "y2": android(gradient, "endY"),
                    })
                    for item in gradient:
                        rgb, alpha = color(android(item, "color"))
                        grad.append(svg_element("stop", {
                            "offset": android(item, "offset"), "stop-color": rgb, "stop-opacity": str(alpha),
                        }))
                    self.defs.append(grad)
                    path.set("fill", f"url(#{identifier})")
                    path.set("fill-opacity", "1")
                target.append(path)
            else:
                raise ValueError(f"Unhandled upstream vector element: {tag}")

    def convert(self, files: list[Path], crop: tuple[int, int, int, int] | None = None) -> bytes:
        sources = [ET.parse(file).getroot() for file in files]
        first = sources[0]
        width = android(first, "width").removesuffix("dp")
        height = android(first, "height").removesuffix("dp")
        viewbox = crop or (0, 0, android(first, "viewportWidth"), android(first, "viewportHeight"))
        root = svg_element("svg", {"width": width, "height": height, "viewBox": " ".join(map(str, viewbox))})
        root.append(self.defs)
        for source in sources:
            self.children(source, root)
        return ET.tostring(root, encoding="utf-8", xml_declaration=True)


def write_json(file: Path, value: dict) -> None:
    file.parent.mkdir(parents=True, exist_ok=True)
    file.write_text(json.dumps(value, indent=2) + "\n")


def sha256(file: Path) -> str:
    return hashlib.sha256(file.read_bytes()).hexdigest()


def audio_info(file: Path) -> dict:
    return json.loads(subprocess.check_output([
        "ffprobe", "-v", "error", "-show_entries",
        "format=duration:stream=codec_name,sample_rate,channels", "-of", "json", str(file),
    ]))


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("upstream", type=Path)
    args = parser.parse_args()
    upstream = args.upstream.resolve()
    commit = subprocess.check_output(["git", "-C", str(upstream), "rev-parse", "HEAD"], text=True).strip()
    if commit != UPSTREAM_COMMIT:
        raise SystemExit(f"Expected upstream {UPSTREAM_COMMIT}, got {commit}")
    resources = Path(__file__).resolve().parents[1] / "BodhiTimer" / "Resources"
    source_res = upstream / "app/src/main/res"
    assets = resources / "Assets.xcassets"
    info = {"author": "xcode", "version": 1}
    write_json(assets / "Contents.json", {"info": info})
    provenance: dict = {
        "repository": "https://github.com/yuttadhammo/BodhiTimer",
        "commit": commit,
        "vectors": {}, "images": {}, "fonts": {}, "sounds": {},
    }

    for name in ("set", "preferences", "play", "pause", "stop", "enso", "launcher"):
        inputs = ([source_res / "drawable-v24/ic_launcher_background.xml", source_res / "drawable/ic_launcher_foreground.xml"]
                  if name == "launcher" else [source_res / f"drawable/{name}.xml"])
        svg = VectorConverter().convert(inputs)
        target = assets / f"{name}.imageset"
        target.mkdir(parents=True, exist_ok=True)
        cairosvg.svg2pdf(bytestring=svg, write_to=str(target / f"{name}.pdf"), dpi=72)
        write_json(target / "Contents.json", {
            "images": [{"filename": f"{name}.pdf", "idiom": "universal"}], "info": info,
            "properties": {"preserves-vector-representation": True, "template-rendering-intent": "original"},
        })
        provenance["vectors"][name] = {
            "sources": [{"path": str(file.relative_to(upstream)), "sha256": sha256(file)} for file in inputs],
            "conversion": "Unchanged pathData, colors, alpha, viewport, and group transforms; Android VectorDrawable to vector PDF.",
        }
        if name == "launcher":
            # Android adaptive icons expose the central 72 dp of their 108 dp canvas.
            icon_svg = VectorConverter().convert(inputs, crop=(18, 18, 72, 72))
            png = cairosvg.svg2png(bytestring=icon_svg, output_width=1024, output_height=1024)
            icon = assets / "AppIcon.appiconset"
            icon.mkdir(parents=True, exist_ok=True)
            Image.open(io.BytesIO(png)).convert("RGB").save(icon / "AppIcon.png")
            write_json(icon / "Contents.json", {
                "images": [{"filename": "AppIcon.png", "idiom": "universal", "platform": "ios", "size": "1024x1024"}],
                "info": info,
            })
            provenance["images"]["AppIcon"] = {"sources": provenance["vectors"][name]["sources"],
                "conversion": "Original adaptive launcher layers composited; central 72x72 viewport cropped from 108x108 canvas, rendered to opaque RGB 1024x1024 PNG. No rounded corners baked in."}

    source_leaf = source_res / "drawable-xxhdpi/leaf.png"
    target_leaf = assets / "leaf.imageset"
    target_leaf.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(source_leaf, target_leaf / "leaf.png")
    write_json(target_leaf / "Contents.json", {
        "images": [{"filename": "leaf.png", "idiom": "universal", "scale": "1x"}], "info": info,
        "properties": {"template-rendering-intent": "original"},
    })
    provenance["images"]["leaf"] = {"source": str(source_leaf.relative_to(upstream)), "sha256": sha256(source_leaf),
        "conversion": "Unmodified original 1024x1024 RGBA PNG; render resizably in SwiftUI."}

    fonts = resources / "Fonts"
    fonts.mkdir(parents=True, exist_ok=True)
    for file in sorted((source_res / "font").glob("*.ttf")):
        shutil.copyfile(file, fonts / file.name)
        font = TTFont(file)
        names = {str(identifier): next(record.toUnicode() for record in font["name"].names if record.nameID == identifier)
                 for identifier in (0, 6, 13, 14)}
        provenance["fonts"][file.name] = {"source": str(file.relative_to(upstream)), "sha256": sha256(file),
            "postScriptName": names["6"], "copyright": names["0"], "license": names["13"], "licenseURL": names["14"]}

    sounds = resources / "Sounds"
    sounds.mkdir(parents=True, exist_ok=True)
    for source in sorted((source_res / "raw").glob("*.ogg")):
        source_info = audio_info(source)
        duration = float(source_info["format"]["duration"])
        rate = min(int(source_info["streams"][0]["sample_rate"]), 44100)
        outputs = [source.stem + ".caf"]
        if duration > 29:
            outputs.append(source.stem + "_full.caf")
        for filename in outputs:
            command = ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", str(source), "-vn", "-map_metadata", "-1",
                       "-acodec", "pcm_s16le", "-ar", str(rate)]
            if not filename.endswith("_full.caf"):
                command += ["-t", "29"]
            subprocess.run(command + [str(sounds / filename)], check=True)
        provenance["sounds"][source.stem] = {
            "source": str(source.relative_to(upstream)), "sha256": sha256(source), "sourceDurationSeconds": duration,
            "conversion": "Vorbis decoded to signed 16-bit little-endian PCM CAF; original channel count; sample rate capped at 44100 Hz; no normalization.",
            "notificationFile": outputs[0], "notificationDurationSeconds": float(audio_info(sounds / outputs[0])["format"]["duration"]),
            "playbackFile": outputs[-1], "playbackDurationSeconds": float(audio_info(sounds / outputs[-1])["format"]["duration"]),
            "notificationTrimmed": duration > 29,
        }

    licenses = resources / "Licenses"
    licenses.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(upstream / "LICENSE", licenses / "BodhiTimer-GPL-3.0.txt")
    write_json(resources / "AssetProvenance.json", provenance)
    print(f"Prepared 7 vector images, the original leaf PNG, app icon, 2 fonts, and {sum(2 if v['notificationTrimmed'] else 1 for v in provenance['sounds'].values())} CAF files.")


if __name__ == "__main__":
    main()

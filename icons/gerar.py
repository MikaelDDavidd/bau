#!/usr/bin/env python3
"""Gera as camadas SVG e o icon.json (Icon Composer) do Baú. Rodar: python3 icons/gerar.py"""
import json, pathlib

ROOT = pathlib.Path(__file__).parent

def svg(body):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">{body}</svg>\n'

def rect(x, y, w, h, r, fill, extra=""):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{fill}"{extra}/>'

def rgb(hexa):
    return "srgb:" + ",".join(f"{int(hexa[i:i+2], 16) / 255:.5f}" for i in (0, 2, 4)) + ",1.00000"

# Baú: uma foto entrando no baú aberto.
bau = {
    "tampa": '<path d="M176 420 C176 248 328 168 512 168 C696 168 848 248 848 420 L848 470 L176 470 Z" fill="#5c2b12"/>',
    "foto": '<g transform="rotate(-7 512 392)">' + rect(312, 236, 400, 330, 30, "#ffffff")
        + '<circle cx="420" cy="330" r="40" fill="#e2852f"/>'
        + '<path d="M344 500 L478 372 L548 440 L604 394 L680 472 L680 534 L344 534 Z" fill="#2f6f63"/></g>',
    "caixa": rect(160, 472, 704, 372, 56, "#3d1c0c") + rect(160, 472, 704, 72, 36, "#7a3b19")
        + rect(448, 500, 128, 160, 34, "#f4e9dc") + '<circle cx="512" cy="566" r="24" fill="#3d1c0c"/>'
        + rect(500, 566, 24, 52, 12, "#3d1c0c"),
}

ICONS = {"Bau": ("d9701f", bau)}

for name, (background, layers) in ICONS.items():
    folder = ROOT / f"{name}.icon"
    (folder / "Assets").mkdir(parents=True, exist_ok=True)
    groups = []
    for layer, body in reversed(list(layers.items())):  # no icon.json o primeiro grupo fica na frente
        (folder / "Assets" / f"{layer}.svg").write_text(svg(body))
        groups.append({
            "layers": [{"image-name": f"{layer}.svg", "name": layer, "glass": False}],
            "shadow": {"kind": "neutral", "opacity": 0.35},
            "translucency": {"enabled": False, "value": 0.5},
        })
    manifest = {"fill": {"solid": rgb(background)}, "groups": groups, "supported-platforms": {"squares": ["macOS"]}}
    (folder / "icon.json").write_text(json.dumps(manifest, indent=2) + "\n")

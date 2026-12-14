"""Renders the app icon: squircle on the Apple grid, a porthole window with a lens."""
import json
import math
import os
import subprocess

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "Porthole", "Assets.xcassets", "AppIcon.appiconset")
os.makedirs(OUT, exist_ok=True)


def squircle(cx, cy, half, n=5.0, steps=240):
    pts = []
    for i in range(steps):
        t = 2 * math.pi * i / steps
        c, s = math.cos(t), math.sin(t)
        x = cx + half * math.copysign(abs(c) ** (2 / n), c)
        y = cy + half * math.copysign(abs(s) ** (2 / n), s)
        pts.append(f"{x:.2f},{y:.2f}")
    return "M" + " L".join(pts) + " Z"


def svg(small):
    ring = 92 if small else 70
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">
  <defs>
    <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#2F6F8F"/>
      <stop offset="1" stop-color="#0E2A3D"/>
    </linearGradient>
    <linearGradient id="brass" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#FFFFFF"/>
      <stop offset="1" stop-color="#C9D8E3"/>
    </linearGradient>
    <radialGradient id="glass" cx="0.38" cy="0.32" r="0.9">
      <stop offset="0" stop-color="#3C86AD"/>
      <stop offset="0.55" stop-color="#14405C"/>
      <stop offset="1" stop-color="#081B29"/>
    </radialGradient>
    <clipPath id="shape"><path d="{squircle(512, 512, 412)}"/></clipPath>
  </defs>
  <path d="{squircle(512, 512, 412)}" fill="url(#bg)"/>
  <g clip-path="url(#shape)">
    <circle cx="512" cy="512" r="{300}" fill="none" stroke="url(#brass)" stroke-width="{ring}"/>
    <circle cx="512" cy="512" r="{300 - ring / 2}" fill="url(#glass)"/>
    <circle cx="512" cy="512" r="{110 if not small else 130}" fill="#061520"/>
    <circle cx="512" cy="512" r="{70 if not small else 84}" fill="#1B5E85"/>
    <circle cx="486" cy="486" r="{26 if not small else 32}" fill="#FFFFFF" fill-opacity="0.85"/>
    {"" if small else '<circle cx="512" cy="512" r="190" fill="none" stroke="#FFFFFF" stroke-opacity="0.10" stroke-width="10"/>'}
  </g>
</svg>
'''


sizes = [(16, 1), (16, 2), (32, 1), (32, 2), (128, 1), (128, 2), (256, 1), (256, 2), (512, 1), (512, 2)]
images = []
for base, scale in sizes:
    px = base * scale
    name = f"icon_{base}x{base}@{scale}x.png"
    src = os.path.join(OUT, "_tmp.svg")
    open(src, "w").write(svg(px <= 64))
    subprocess.run(["rsvg-convert", "-w", str(px), "-h", str(px), src, "-o", os.path.join(OUT, name)], check=True)
    images.append({"filename": name, "idiom": "mac", "scale": f"{scale}x", "size": f"{base}x{base}"})
os.remove(os.path.join(OUT, "_tmp.svg"))
open(os.path.join(OUT, "Contents.json"), "w").write(json.dumps({"images": images, "info": {"author": "xcode", "version": 1}}, indent=2))

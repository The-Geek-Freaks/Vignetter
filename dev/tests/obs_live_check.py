"""Live check of Vignetter inside a real OBS Studio (obs-websocket 5).

The filter renders a plain colour source through the real graphics pipeline;
every pixel that is read is compared with a Python model of the shader. The
second half drives the properties the way the Filters dialog does.

    docker build -t obs-rig dev/rig
    docker run --rm -e RIG_SCRIPTS=vignetter.lua -v "$PWD":/work obs-rig dev/tests/obs_live_check.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "rig"))
from obsrig import Checks, Rig, close, obs_color  # noqa: E402

KIND = "vignetter_filter"
SCENE, SRC, FLT = "Vignetter Test (temp)", "Vignetter Test Color", "Vignetter Test Filter"
W, H = 320, 180
BASE = (204, 102, 51)
POINTS = [(160, 90), (2, 2), (317, 177), (160, 3), (316, 90), (80, 45), (240, 135), (40, 100), (300, 20)]

DEFAULTS = {
    "inner_radius": 0.9, "outer_radius": 1.5, "opacity": 0.8, "center_x": 0.5, "center_y": 0.5,
    "shape_strength": 1.0, "rotation": 0.0, "aspect_ratio": 1.0, "shape_type": 0, "blend_mode": 0,
    "use_color": False, "vignette_color": obs_color(0, 0, 0), "classic": False,
}


def model(x: int, y: int, s: dict) -> tuple[int, int, int]:
    """What the shader has to produce for an opaque BASE pixel at (x, y)."""
    u, v = (x + 0.5) / W, (y + 0.5) / H
    dx, dy = u - s["center_x"], v - s["center_y"]
    ang = math.radians(s["rotation"])
    sn, cs = math.sin(ang), math.cos(ang)
    px, py = dx * cs + dy * sn, dy * cs - dx * sn
    ax, ay = abs(px * s["aspect_ratio"] * 2.0), abs(py * 2.0)
    dist = math.hypot(ax, ay)
    shape = s["shape_type"]
    if shape == 3:
        dist = dist * (0.8 + 0.2 * math.sin(math.atan2(ay, ax + 1e-6) * 5.0)) * s["shape_strength"]
    elif shape == 2:
        dist = (ax + ay) * 0.7 * s["shape_strength"]
    elif shape == 1:
        dist = max(ax, ay) * s["shape_strength"]
    falloff = max(dist - s["inner_radius"], 0.0) / max(s["outer_radius"] - s["inner_radius"], 0.01)
    factor = min(max(1.0 - falloff, 0.0), 1.0)
    amount = (1.0 - factor) * s["opacity"]
    c = [ch / 255.0 for ch in BASE]
    if s["use_color"]:
        col_int = s["vignette_color"]
        col = [(col_int & 0xFF) / 255.0, ((col_int >> 8) & 0xFF) / 255.0, ((col_int >> 16) & 0xFF) / 255.0]
        mode = s["blend_mode"]
        out = []
        for ch, cc in zip(c, col):
            if mode == 3:
                b = 0.5 + (cc - 0.5) * amount
                out.append(2.0 * ch * b if ch < 0.5 else 1.0 - 2.0 * (1.0 - ch) * (1.0 - b))
            elif mode == 2:
                out.append(1.0 - (1.0 - ch) * (1.0 - cc * amount))
            elif mode == 1:
                out.append(ch * (1.0 + (cc - 1.0) * amount))
            else:
                out.append(ch + (cc - ch) * amount)
    elif s["classic"]:
        vertical = 0.5 + math.sin(v * math.pi) * 0.9
        out = [ch * (1.0 - s["opacity"]) + ch * factor * vertical * s["opacity"] for ch in c]
    else:
        out = [ch * (1.0 - amount) for ch in c]
    return tuple(round(min(max(ch, 0.0), 1.0) * 255.0) for ch in out)


def main() -> int:
    t = Checks()
    rig = Rig()
    print(rig.version())
    t.check("filter kind registered", KIND in rig.filter_kinds())

    rig.scene(SCENE)
    try:
        rig.color_source(SCENE, SRC, BASE, W, H)
        base = rig.screenshot(SRC, W, H).getpixel((160, 90))
        t.check("baseline colour", close(base, BASE), base)

        rig.add_filter(SRC, FLT, KIND, {})

        def render_matches(name: str, overrides: dict, tol: int = 3) -> None:
            s = dict(DEFAULTS)
            s.update(overrides)
            rig.replace(SRC, FLT, overrides)
            img = rig.screenshot(SRC, W, H)
            worst, where = 0, None
            for x, y in POINTS:
                got, want = img.getpixel((x, y)), model(x, y, s)
                diff = max(abs(int(a) - int(b)) for a, b in zip(got[:3], want))
                if diff > worst:
                    worst, where = diff, f"({x},{y}) got {got[:3]} want {want}"
            t.check(name, worst <= tol, f"max diff {worst}" + (f" at {where}" if worst > tol else ""))

        # -- rendering --------------------------------------------------------
        img = rig.screenshot(SRC, W, H)
        centre, corner = img.getpixel((160, 90)), img.getpixel((2, 2))
        t.check("defaults: centre untouched", close(centre, BASE), centre)
        t.check("defaults: corner darkened", sum(corner[:3]) < 0.5 * sum(BASE), corner)
        t.check("defaults: corner stays opaque", corner[3] == 255, corner)
        render_matches("defaults match the model", {})
        render_matches("small soft oval, off centre", {"inner_radius": 0.3, "outer_radius": 0.9, "opacity": 1.0,
                                                       "center_x": 0.35, "center_y": 0.6, "aspect_ratio": 1.4})
        for shape, label in ((1, "rectangle"), (2, "diamond"), (3, "star")):
            render_matches(f"shape {label}, rotated", {"shape_type": shape, "inner_radius": 0.4, "outer_radius": 1.1,
                                                       "shape_strength": 1.3, "rotation": 30.0, "opacity": 0.9}, tol=4)
        colour = obs_color(40, 90, 230)
        for mode, label in ((0, "normal"), (1, "multiply"), (2, "screen"), (3, "overlay")):
            render_matches(f"colour blend {label}", {"use_color": True, "vignette_color": colour, "blend_mode": mode,
                                                     "inner_radius": 0.2, "outer_radius": 1.2, "opacity": 0.9})
        render_matches("classic 2.0 darkening", {"classic": True})
        rig.replace(SRC, FLT, {"classic": True})
        t.check("classic 2.0: centre brighter than the source",
                rig.screenshot(SRC, W, H).getpixel((160, 90))[1] > BASE[1] + 20)

        rig.replace(SRC, FLT, {"opacity": 0.0})
        img = rig.screenshot(SRC, W, H)
        t.check("opacity 0 is the identity", all(close(img.getpixel(p), BASE, 1) for p in POINTS))
        rig.enabled(SRC, FLT, False)
        t.check("disabled filter shows the source", close(rig.screenshot(SRC, W, H).getpixel((2, 2)), BASE, 1))
        rig.enabled(SRC, FLT, True)

        # -- presets, driven like the Filters dialog ----------------------------
        rig.replace(SRC, FLT, {"center_x": 0.3})
        rig.helper("props", SRC, FLT)
        t.check("opening the dialog changes nothing", rig.settings(SRC, FLT) == {"center_x": 0.3}, rig.settings(SRC, FLT))

        rig.helper("pick", SRC, FLT, "preset_selection", "s", "cyberpunk")
        s = rig.settings(SRC, FLT)
        t.check("preset applied on selection", abs(s.get("inner_radius", 0) - 0.5) < 1e-6 and s.get("shape_type") == 1
                and s.get("use_color") is True and abs(s.get("rotation", 0) - 30.0) < 1e-6, s)
        t.check("preset keeps the position", abs(s.get("center_x", 0) - 0.3) < 1e-6, s.get("center_x"))
        render_matches_settings = dict(DEFAULTS)
        render_matches_settings.update(s)
        img = rig.screenshot(SRC, W, H)
        t.check("preset is rendered", all(close(img.getpixel(p), model(p[0], p[1], render_matches_settings), 4) for p in POINTS))

        rig.set(SRC, FLT, opacity=0.33)
        rig.helper("props", SRC, FLT)
        rig.helper("props", SRC, FLT)
        t.check("reopening the dialog keeps changed sliders", abs(rig.settings(SRC, FLT).get("opacity", 0) - 0.33) < 1e-6,
                rig.settings(SRC, FLT).get("opacity"))

        rig.helper("pick", SRC, FLT, "preset_selection", "s", "cinematic")
        s = rig.settings(SRC, FLT)
        t.check("next preset leaves nothing behind", s.get("shape_type") == 0 and s.get("use_color") is False
                and abs(s.get("rotation", 1)) < 1e-6 and abs(s.get("aspect_ratio", 0) - 1.3) < 1e-6
                and abs(s.get("opacity", 0) - 0.85) < 1e-6, s)

        rig.set(SRC, FLT, opacity=0.2)
        rig.helper("click", SRC, FLT, "apply_preset_button")
        t.check("'apply preset again' restores the preset", abs(rig.settings(SRC, FLT).get("opacity", 0) - 0.85) < 1e-6,
                rig.settings(SRC, FLT).get("opacity"))

        rig.helper("pick", SRC, FLT, "preset_selection", "s", "")
        t.check("'custom' keeps the current values", abs(rig.settings(SRC, FLT).get("opacity", 0) - 0.85) < 1e-6)

        # -- settings saved by Vignetter 2.0 -------------------------------------
        rig.remove_filter(SRC, FLT)
        rig.add_filter(SRC, FLT, KIND, {
            "preset_selection": "sepia", "use_color": True, "blend_mode": 1, "opacity": 0.44,
            "vignette_color_r": 0.5, "vignette_color_g": 0.35, "vignette_color_b": 0.2,
        })
        s = rig.settings(SRC, FLT)
        t.check("2.0 colour sliders become the colour setting",
                s.get("vignette_color") == obs_color(128, 89, 51) and "vignette_color_r" not in s, s)
        rig.helper("props", SRC, FLT)
        t.check("2.0 preset selection is not applied again", abs(rig.settings(SRC, FLT).get("opacity", 0) - 0.44) < 1e-6,
                rig.settings(SRC, FLT).get("opacity"))
        t.check("a filter adjusted in 2.0 keeps the 2.0 rendering", s.get("classic") is True and s.get("settings_version") == 3, s)
        migrated = dict(DEFAULTS)
        migrated.update(rig.settings(SRC, FLT))
        img = rig.screenshot(SRC, W, H)
        t.check("migrated filter is rendered", all(close(img.getpixel(p), model(p[0], p[1], migrated), 3) for p in POINTS))

        rig.remove_filter(SRC, FLT)
        rig.add_filter(SRC, FLT, KIND, {"opacity": 0.6, "inner_radius": 0.5})
        old_look = dict(DEFAULTS)
        old_look.update(rig.settings(SRC, FLT))
        img = rig.screenshot(SRC, W, H)
        t.check("a dark vignette from 2.0 is rendered as in 2.0", old_look.get("classic") is True
                and all(close(img.getpixel(p), model(p[0], p[1], old_look), 3) for p in POINTS), old_look.get("classic"))
        rig.remove_filter(SRC, FLT)
        rig.add_filter(SRC, FLT, KIND, {})
        t.check("a new filter uses the corrected rendering", rig.settings(SRC, FLT).get("classic") is not True
                and close(rig.screenshot(SRC, W, H).getpixel((160, 90)), BASE, 1), rig.settings(SRC, FLT))

        # -- two filters on one source -------------------------------------------
        rig.add_filter(SRC, FLT + " 2", KIND, {"use_color": True, "vignette_color": obs_color(255, 255, 255),
                                              "inner_radius": 0.0, "outer_radius": 0.01, "opacity": 1.0})
        t.check("second filter stacks on the first", close(rig.screenshot(SRC, W, H).getpixel((2, 2)), (255, 255, 255), 2))
    finally:
        rig.cleanup()

    log = rig.log_text()
    if log is not None:
        bad = [ln for ln in log.splitlines() if "Vignetter" in ln and ("error" in ln.lower() or "warn" in ln.lower())]
        bad += [ln for ln in log.splitlines() if "device_draw" in ln or "Failed to create effect" in ln.lower()]
        t.check("no Vignetter errors in the OBS log", not bad, bad[:3])
        t.check("shader was built", "[Vignetter] v" in log and "shader ready" in log)
    return t.summary()


if __name__ == "__main__":
    sys.exit(main())

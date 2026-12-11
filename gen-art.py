"""Gera a logo da tela de abertura e o tema de janelas (botoes _ [] X)."""
import math, os

def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    open(path, "w", encoding="utf-8", newline="\n").write(text)

def svg(w, h, body):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">\n{body}\n</svg>\n'

# logo do ArOS: um "A" branco com um arco em volta, em azul e verde-agua
LOGO = svg(200, 200, """<defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1">
<stop offset="0" stop-color="#34d8c4"/><stop offset="1" stop-color="#4f6bff"/></linearGradient></defs>
<rect x="12" y="12" width="176" height="176" rx="44" fill="url(#g)"/>
<path d="M58 150L100 50l42 100" fill="none" stroke="#fff" stroke-width="18" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M62 122q38 -24 76 0" fill="none" stroke="#fff" stroke-width="12" stroke-linecap="round"/>""")
write("rootfs/usr/share/plasma/look-and-feel/aros/contents/splash/logo.svg", LOGO)
write("rootfs/usr/share/icons/hicolor/scalable/apps/aros.svg", LOGO)

THEME = "rootfs/usr/share/aurorae/themes/ArOS"
parts, x = [], 0
for prefix, color in (("decoration", "#30302e"), ("decoration-inactive", "#4a4945")):
    y = 0
    for row, h in (("top", 32), ("", 8), ("bottom", 2)):
        cx = x
        for col, w in (("left", 2), ("", 8), ("right", 2)):
            name = "-".join(p for p in (row + col,) if p) or "center"
            parts.append(f'<rect id="{prefix}-{name}" x="{cx}" y="{y}" width="{w}" height="{h}" fill="{color}"/>')
            cx += w
        y += h
    x += 20
write(f"{THEME}/decoration.svg", svg(40, 42, "\n".join(parts)))

GLYPHS = {
    "minimize": '<rect x="{x}" y="14" width="12" height="2" fill="#fff"/>',
    "maximize": '<rect x="{x}" y="5" width="11" height="11" fill="none" stroke="#fff" stroke-width="2"/>',
    "restore": '<path d="M{x3} 6V4h9v9h-2" fill="none" stroke="#fff" stroke-width="1.6"/><rect x="{x}" y="7" width="9" height="9" fill="none" stroke="#fff" stroke-width="1.6"/>',
    "close": '<path d="M{x} 5l11 11M{x11} 5l-11 11" stroke="#fff" stroke-width="2.2"/>',
}
for name, glyph in GLYPHS.items():
    states = []
    for i, state in enumerate(("active", "hover", "pressed", "inactive")):
        left = i * 30
        hot = "#c42b1c" if name == "close" else "#3d6bff"
        bg = {"hover": hot, "pressed": "#2c4fc4"}.get(state)
        back = f'<rect x="{left}" y="0" width="28" height="22" rx="4" fill="{bg or "#000"}" fill-opacity="{1 if bg else 0}"/>'
        g = glyph.format(x=left + 8, x3=left + 11, x11=left + 19)
        op = ' opacity="0.5"' if state == "inactive" else ""
        states.append(f'<g id="{state}-center"{op}>{back}{g}</g>')
    write(f"{THEME}/{name}.svg", svg(118, 22, "\n".join(states)))

write(f"{THEME}/ArOSrc", """[General]
ActiveTextColor=255,255,255,255
InactiveTextColor=190,190,190,255
TitleAlignment=Center

[Layout]
BorderLeft=2
BorderRight=2
BorderBottom=2
TitleEdgeTop=5
TitleEdgeBottom=5
TitleEdgeLeft=4
TitleEdgeRight=4
TitleEdgeTopMaximized=5
TitleEdgeBottomMaximized=5
TitleEdgeLeftMaximized=4
TitleEdgeRightMaximized=4
TitleHeight=22
ButtonWidth=28
ButtonHeight=22
ButtonSpacing=2
""")
write(f"{THEME}/metadata.desktop", "[Desktop Entry]\nName=ArOS\nX-KDE-PluginInfo-Name=ArOS\n")

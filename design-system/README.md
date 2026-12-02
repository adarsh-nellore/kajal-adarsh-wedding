# Kajal & Adarsh — Design System (print handoff)

A compact design system extracted from the wedding website (`kajal-adarsh.club`) for sharing with print designers.

**Event:** February 19–21, 2027 · Mexico City  
**Tone:** Warm dark ground, gold headings, cream body text, classic serif pairing.

---

## What’s inside

| Path | Purpose |
|------|---------|
| `tokens/colors.json` | Named color roles (hex / rgb) — ASE-friendly list |
| `tokens/colors.css` | CSS custom properties |
| `tokens/typography.json` | Font roles, weights, site type scale |
| `tokens/typography.css` | CSS font stacks + scale variables |
| `fonts/FONTS.md` | Download links + license notes (no font binaries bundled) |
| `usage/color-usage.md` | When to use each color in print |
| `usage/type-scale.md` | Heading / body hierarchy for invitations & collateral |
| `examples/preview.html` | Open in a browser for a live swatch + type sheet |

---

## Quick start for print

1. Open `examples/preview.html` in a browser (loads Google Fonts for on-screen proofing).
2. Pull hex values from `tokens/colors.json` into Illustrator / InDesign / Figma.
3. Install fonts per `fonts/FONTS.md` (do **not** assume font files are in this zip).
4. Follow `usage/` for role guidance — don’t invent a third display face.

### Core palette (website canonical)

| Role | Name | Hex | RGB |
|------|------|-----|-----|
| Background | Ground | `#121212` | `18, 18, 18` |
| Text | Cream | `#EAE3D6` | `234, 227, 214` |
| Primary / Accent | Gold | `#CDA45E` | `205, 164, 94` |
| Secondary | Camel | `#C49E78` | `196, 158, 120` |

### Core type

| Role | Family | Weights |
|------|--------|---------|
| Display / headings | **Jaini** | 400 |
| Body / UI | **EB Garamond** | 400, 500 |

Both are Google Fonts (OFL). See `fonts/FONTS.md`.

---

## Surfaces this system covers

1. **Wedding site** (`index.html`) — canonical tokens above.
2. **Save-the-date** — near-black `#0E0E0E` + ivory `#EFE7D2`; prefers *Latienne Pro* (not loaded on the web; falls back to Cormorant Garamond). Treat as a sibling palette, not a replacement.
3. **Invite email** — light paper: `#E9DBC0` / `#D4B481` with ink `#141414`. Use when designing light print pieces (cards, inserts).

---

## How to share

Zip is at repo root: `kajal-adarsh-design-system.zip`

```bash
# recreate zip after edits
cd /path/to/kajal-adarsh-wedding
zip -r kajal-adarsh-design-system.zip design-system -x "*.DS_Store"
```

Send the zip via Drive / Dropbox / email. This folder is **not** required for the live site; committing is optional.

---

## Licensing caveat

Font **binaries are not included**. Google Fonts used on the site (Jaini, EB Garamond, Cormorant Garamond) are typically OFL and freely downloadable for print — still verify the license on each font’s Google Fonts page before commercial redistribution. **Latienne Pro** (Adobe) is commercial; do not redistribute without an Adobe Fonts / desktop license.

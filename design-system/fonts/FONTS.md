# Fonts — download & licensing

**No font binaries are bundled in this design system.**  
The wedding site loads fonts from Google Fonts (CDN). There are no `.woff` / `.woff2` / `.ttf` / `.otf` files in the repo.

---

## Canonical pair (wedding website + recommended for most print)

### 1. Jaini — Display / headings

- **Use:** Hero names, section titles, day numbers, CTAs  
- **Weights on site:** 400 only  
- **Download:** https://fonts.google.com/specimen/Jaini  
- **CSS (web):** `family=Jaini`  
- **License:** Check the Google Fonts page (typically SIL Open Font License). OFL allows desktop/print use and redistribution *of the font files* under OFL terms — still confirm before shipping to vendors.

### 2. EB Garamond — Body

- **Use:** Paragraphs, subheads (weight 500), UI, email body  
- **Weights on site:** 400, 500  
- **Download:** https://fonts.google.com/specimen/EB+Garamond  
- **CSS (web):** `family=EB+Garamond:wght@400;500`  
- **License:** Typically OFL — confirm on Google Fonts.

**One-click Google Fonts CSS for proofing:**

```
https://fonts.googleapis.com/css2?family=Jaini&family=EB+Garamond:wght@400;500&display=swap
```

---

## Save-the-date variant

| Face | Status | Notes |
|------|--------|--------|
| **Cormorant Garamond** | Loaded on STD page via Google Fonts | https://fonts.google.com/specimen/Cormorant+Garamond — weights 400, 500, italic 400 |
| **Latienne Pro** | Preferred in CSS stack only; **not** loaded from a CDN | Adobe / commercial. Requires Adobe Fonts or a desktop license. **Do not redistribute** without entitlement. |

If the print designer needs to match the STD slideshow closely and has Adobe access, use Latienne Pro. Otherwise use **Cormorant Garamond** or fall back to **EB Garamond** for a coherent family across pieces.

---

## System fallbacks (always available)

`Georgia`, `Times New Roman`, generic `serif` — acceptable for drafts only; final print should use the licensed brand faces.

---

## What you should do for print production

1. Designer downloads Jaini + EB Garamond from Google Fonts (and Cormorant / Latienne if needed).  
2. Install on the machine used for InDesign / Illustrator.  
3. Package the *print job* with fonts per Adobe’s package workflow (respect each EULA).  
4. Do **not** commit or email proprietary Adobe font files unless you own redistribution rights.

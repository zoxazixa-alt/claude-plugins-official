# Closet Pop

A playful wardrobe app: photograph or screenshot clothes, lift them off the background, drag them into outfits, and get styled by **Pip**, an AI stylist that can see your pieces.

## What it does

- **Scan**: take a photo, upload one, or paste a screenshot from a shop. The background is removed on your device with U²-Net (u2netp) running in onnxruntime-web. A flood-fill "clean backdrop" cut covers plain product shots and browsers without WebAssembly. Touch-up tools: erase, restore, magic wand, tighter/looser cut, undo.
- **Closet**: cut-out "sticker" cards with category tags, detected colours (named the way fashion names them), a closet colour bar you can filter by, and a wishlist for things you don't own yet.
- **Studio**: drag pieces onto a cutting-mat board, move, pinch or handle to resize and rotate, flip, layer, auto-arrange as a flat lay. Use a photo of yourself as the backdrop to try things on. Save looks to a lookbook or download the board as an image.
- **Pip**:
  - tags each scan (name, category, fabric, fit, style, formality, warmth)
  - builds three outfits for an occasion, vibe and weather, explaining the colour harmony (tonal, analogous, complementary, neutral + pop, and so on)
  - rates the look on your board and suggests swaps
  - answers "Should I buy it?" for wishlist screenshots
  - chats about your closet

  Pip sees your closet through labelled contact-sheet images. Without Claude, Pip falls back to an offline colour-theory engine with the same output shape.

## Running it

- **Inside Claude** (full experience: AI stylist, closet saved to your account): open the published artifact.
- **Anywhere else**: serve this folder and open `index.html`, for example `npx serve closet-pop`. The closet is saved in that browser (IndexedDB), Pip runs in offline mode, and the onnxruntime wasm loads from jsDelivr.

## Layout

```
src/            source: index.html (markup), styles.css, and the scripts
  bgremove.js   background removal (U²-Net + flood fill + magic wand)
  color.js      palette extraction, colour names, outfit harmony scoring
  samples.js    illustrated sample pieces
  store.js      storage (Claude db + assets, or IndexedDB)
  stylist.js    Pip: prompts for Claude, plus the offline engine
  app.js        UI
models/         u2netp.onnx (4.5 MB)
build.mjs       node build.mjs → dist/index.html (artifact page) and index.html (standalone)
```

Publishing as an artifact also needs `models/u2netp-onnx.wasm` (a copy of `u2netp.onnx`, renamed because artifacts don't serve `.onnx`) and `ort/ort-wasm-simd.wasm` from `onnxruntime-web@1.17.3/dist`.

## Credits

- U²-Net by Xuebin Qin et al. (Apache-2.0); u2netp weights as distributed by rembg.
- onnxruntime-web (MIT).
- Fonts: Bagel Fat One and Fredoka (Google Fonts, OFL).

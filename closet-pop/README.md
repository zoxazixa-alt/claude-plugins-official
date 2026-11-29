# Closet Pop

A playful wardrobe app: photograph or screenshot clothes, lift them off the background, drag them into outfits, and get styled by **Pip**, an AI stylist that can see your pieces.

## One page, twelve rooms

The whole app is a single zoomable map. Zoomed out, you see twelve rooms: Tops, Bottoms, Dresses, Outerwear, Shoes, Bags, Accessories, My Closet, Wishlist, Studio, Pip and Scan. Each tile shows a live preview of what's inside. Tap a room and the camera flies in, then the room's page fades in at the end of the flight. "Map" (top-left or in the dock) flies back out, and moving between rooms always passes through the map.

Every room has its own flight, effects and title card, all framed by letterbox bars:

| Room | Camera move | Effects |
| --- | --- | --- |
| Tops | banking swoop along an arc | diagonal speed lines, title slides in skewed |
| Bottoms | rises, then drops like an elevator and bounces | vertical streaks, landing shockwave and dust |
| Dresses | full 360° twirl while zooming | swirling sparkles, title spins in |
| Outerwear | 3D door swing | frosty fog sweep, title flips in |
| Shoes | accelerating dive, then a stomp with screen shake | flash, shockwave rings, debris, stamped title |
| Bags | whip pan across the map | horizontal motion streaks |
| Accessories | gentle push-in | cartoon iris with gold sparkles |
| My Closet | slow cinematic dolly | light rays, floating dust, title tracks in |
| Wishlist | dreamy drift | soft-focus blur, pink haze, rising hearts |
| Studio | crane shot tilting down onto the mat | clapperboard snap, film sprockets, REC counter |
| Pip | hyperspace warp | star streaks and a lemon flash |
| Scan | autofocus hunting, then a lock-on | laser sweep, grid, closing brackets, shutter flash |

The camera and effects live in `src/world.js`, and reduced-motion settings skip the flights.

## Night mode

The moon button in the top bar starts a thunderstorm: clouds roll in, rain falls, three lightning bolts strike (each fork is generated fresh), the screen shakes, and thunder plays, synthesised live with Web Audio. On the brightest flash the whole app switches to a black, blue and grey palette, and soft rain keeps falling on the map, with a distant flicker now and then. The sun button plays a sunrise burst with a chime and brings the colour back. The choice is remembered in the browser. Flashes are limited to three per second, and reduced-motion settings get a calm fade instead (`src/storm.js`).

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
  world.js      the zoomable map, camera flights and cinematic effects
  app.js        UI
models/         u2netp.onnx (4.5 MB)
build.mjs       node build.mjs → dist/index.html (artifact page) and index.html (standalone)
```

Publishing as an artifact also needs `models/u2netp-onnx.wasm` (a copy of `u2netp.onnx`, renamed because artifacts don't serve `.onnx`) and `ort/ort-wasm-simd.wasm` from `onnxruntime-web@1.17.3/dist`.

## Credits

- U²-Net by Xuebin Qin et al. (Apache-2.0); u2netp weights as distributed by rembg.
- onnxruntime-web (MIT).
- Fonts: Bagel Fat One and Fredoka (Google Fonts, OFL).

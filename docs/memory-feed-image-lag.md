# Memory Feed Scroll Lag — Diagnosis and Fix

## Problem

The Memory Feed (`SciFiFeedScreen`) froze for a few hundred milliseconds the
**first time** new cards scrolled into view. Scrolling back over already-seen
cards was smooth.

## Diagnosis (Chrome profile build)

- First scroll: frame gaps up to **333 ms**, with long main-thread tasks.
- Repeat scroll over the same content: ~16.7 ms — smooth.
- Trace showed **JPEG decodes over 100 ms** and heavy WebGL `texImage2D`
  (GPU texture upload) time on the first appearance of each image.
- The feed images are originals of roughly **3000–4100 px** (e.g.
  `AmalaPaul 1.jpg`: 3276×4096, ~1.8 MB), displayed at only a few hundred
  pixels.
- On Flutter web the HTML-image loading path ignores `memCacheWidth`, so the
  browser still decoded the full-resolution files.

Earlier attempts that did **not** fix it: a keep-alive window, bounded image
prefetching, and `memCacheWidth` — none of them reduced the amount of pixels
being decoded and uploaded to the GPU.

## Fix Overview

Serve **small resized image files** for feed cards, and keep the
**full-resolution originals** only for the full-screen image viewer. Resizing
is done on-demand by **Cloudflare Image Transformations** in front of the R2
bucket — no thumbnail files, no backfill, no data changes.

Result: a 3276×4096 / 1.8 MB JPEG arrives at the card as ~600 px / ~43 KB
(~31 KB as AVIF) — roughly 98% smaller.

---

## Cloudflare Side (one-time setup)

The `celebrity-pics` R2 bucket is already served through a custom domain:

```text
https://cdn.thefridaymovies.com/<object-key>
```

1. Cloudflare Dashboard → **Images & Stream → Transformations**.
2. Enable transformations for the **`thefridaymovies.com`** zone.
   (Billing: first 5,000 unique transformations/month are free; each unique
   resized URL counts once and is cached at the edge.)
3. Same-zone sources are allowed by default, so `cdn.thefridaymovies.com`
   needs no extra allow-listing.

### Resized URL format

Insert `/cdn-cgi/image/<options>/` between the domain and the object path:

```text
Original:
https://cdn.thefridaymovies.com/celebs/AmalaPaul%201.jpg

Resized (~43 KB, aspect ratio preserved):
https://cdn.thefridaymovies.com/cdn-cgi/image/width=600,fit=scale-down,quality=85,format=auto/celebs/AmalaPaul%201.jpg
```

Options used:

| Option | Meaning |
|---|---|
| `width=600` | Serve a 600 px-wide variant |
| `fit=scale-down` | Only shrink, never upscale; keeps aspect ratio |
| `quality=85` | JPEG/WebP/AVIF quality |
| `format=auto` | AVIF/WebP for browsers that support them, JPEG otherwise |

Verify with:

```bash
curl -s -o nul -w "%{http_code} %{size_download} %{content_type}\n" \
  "https://cdn.thefridaymovies.com/cdn-cgi/image/width=600,fit=scale-down,quality=85,format=auto/celebs/AmalaPaul%201.jpg"
```

Expected: `200`, a small byte size, and `image/avif` or `image/webp`/`image/jpeg`.

---

## App Side

### Helper — `lib/app/core/config/r2_config.dart`

`R2Config.sizedImageUrl(url, width: W)` rewrites CDN URLs into the
`/cdn-cgi/image/...` form. URLs not on `cdn.thefridaymovies.com` pass through
unchanged, so local/other assets are unaffected.

### Where it is applied

| Place | Width | Why |
|---|---|---|
| `TransmissionCard._Frame` (Memory Feed, `transmission_card.dart`) | `memCacheWidth` (600 / 760) | The lag source; feed frames ≈600 px cover high-DPI card widths |
| `PostCardWidget` media images (`post_card_widget.dart`) | 760 (single) / 600 (strip) | Same full-size URLs, same risk |
| `PostCardWidget` avatar | 96 | 40 px circle, no need for the original |

`memCacheWidth` is still passed so native builds also cap the decoded size
(web ignores it; the CDN transform does the real work there).

### What did NOT change

- **Image viewer** (`ImmersivePostDetailScreen`) still opens the original
  full-resolution URLs — tapping a photo shows the original quality.
- Post data / JSON unchanged — the same URL is resized on the fly, no new
  fields or thumbnail columns.
- R2 objects unchanged — originals are never modified.

---

## Verification

- `flutter analyze`: clean (only pre-existing style notices).
- Manual: Memory Feed first scroll is now smooth; no more multi-hundred-ms
  gaps on first image appearance.

## Notes / Future

- If `celebs_screen.dart` (same full-size celeb URLs) ever feels slow, apply
  `R2Config.sizedImageUrl` there too.
- Any new screen that lists CDN images in a grid/feed should use
  `sizedImageUrl` sized to `display width × device pixel ratio`.
- Transformation usage is visible in the dashboard (Images → Transformations,
  "Unique transformations" counter, 5,000/month free).

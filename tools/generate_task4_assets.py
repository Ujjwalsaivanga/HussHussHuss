"""Generate Task 4 (Kitchen Dining Cloth & Folded Code Paper) sprites via DeepAI or MiniMax-H3-Image.

Usage (DeepAI):
    $env:DEEPAI_API_KEY = "your_deepai_key"
    python tools/generate_task4_assets.py --provider deepai

Usage (MiniMax):
    $env:MINIMAX_API_KEY = "your_minimax_key"
    python tools/generate_task4_assets.py --provider minimax

Optional flags:
    --provider auto    Auto-select from DEEPAI_API_KEY or MINIMAX_API_KEY (default: auto)
    --size 2720x1536   Image size sent to MiniMax-H3-Image (default: 2720x1536)
    --from-raw         Re-process existing raw images in assets/sprites/raw_task4/ without calling API
    --tolerance 48     Color distance threshold for background removal (default: 48)
"""

from __future__ import annotations

import argparse
from collections import deque
from pathlib import Path
import os
import sys
from typing import Iterable

from PIL import Image
import requests

MINIMAX_API_URL = "https://api.minimax.io/v1/images/generations"
MINIMAX_MODEL_NAME = "MiniMax-H3-Image"
DEEPAI_API_URL = "https://api.deepai.org/api/text2img"

REPO_ROOT = Path(__file__).resolve().parent.parent
SPRITES_DIR = REPO_ROOT / "assets" / "sprites"
RAW_DIR_TASK4 = SPRITES_DIR / "raw_task4"
RAW_DIR_TASK5 = SPRITES_DIR / "raw_task5"
RAW_DIR = RAW_DIR_TASK4

STYLE_PREFIX = (
    "Detailed cute warm-toned 2D pixel art game prop, crisp pixel edges, clean dark outline, "
    "cozy indie mystery aesthetic, side-on slight 3/4 view, isolated single centered object on a "
    "plain solid flat bright cyan #00e5ff background, no cast shadow on background, no text, no watermark"
)

TASK4_SPECS = [
    {
        "id": "dining_cloth",
        "raw_dir": RAW_DIR_TASK4,
        "prompt": (
            f"{STYLE_PREFIX}. A neat red-and-cream checkered kitchen dining cloth draped folded "
            "flat over a wooden counter edge, subtle cloth wrinkles, warm cozy colors."
        ),
        "outputs": [
            ("ui_dining_cloth.png", (160, 104)),
            ("dining_cloth.png", (34, 16)),
        ],
    },
    {
        "id": "dining_cloth_lifted",
        "raw_dir": RAW_DIR_TASK4,
        "prompt": (
            f"{STYLE_PREFIX}. The same red-and-cream checkered kitchen dining cloth peeled and "
            "folded back to the left side, revealing a small corner of aged cream paper beneath it."
        ),
        "outputs": [
            ("ui_dining_cloth_lifted.png", (160, 104)),
            ("dining_cloth_lifted.png", (34, 16)),
        ],
    },
    {
        "id": "code_paper",
        "raw_dir": RAW_DIR_TASK4,
        "prompt": (
            f"{STYLE_PREFIX}. A small folded rectangular aged cream paper note with crisp crease lines "
            "and faint pencil rules, blank center area with no letters or numbers."
        ),
        "outputs": [
            ("ui_code_paper.png", (140, 110)),
            ("icon_code_paper.png", (16, 18)),
        ],
    },
]

TASK5_SPECS = [
    {
        "id": "suitcase_locked",
        "raw_dir": RAW_DIR_TASK5,
        "prompt": (
            f"{STYLE_PREFIX}. A vintage warm reddish-brown leather suitcase strapped with dark leather "
            "belts and brass buckles, tightly shut with a small brass combination lock clasp."
        ),
        "outputs": [
            ("ui_suitcase_locked.png", (160, 120)),
            ("suitcase_locked.png", (30, 22)),
        ],
    },
    {
        "id": "suitcase_open",
        "raw_dir": RAW_DIR_TASK5,
        "prompt": (
            f"{STYLE_PREFIX}. The same vintage warm reddish-brown leather suitcase unbuckled with its "
            "lid hinged open upward, showing soft cream lining and a woven crimson tassel inside."
        ),
        "outputs": [
            ("ui_suitcase_open.png", (160, 120)),
            ("suitcase_open.png", (30, 22)),
        ],
    },
    {
        "id": "missing_tassel",
        "raw_dir": RAW_DIR_TASK5,
        "prompt": (
            f"{STYLE_PREFIX}. A delicate handmade woven crimson-red thread tassel with a small "
            "golden-brass bead cap and wooden ring loop at the top."
        ),
        "outputs": [
            ("ui_missing_tassel.png", (120, 120)),
            ("icon_tassel.png", (12, 18)),
        ],
    },
    {
        "id": "suitcase_lock_ui",
        "raw_dir": RAW_DIR_TASK5,
        "prompt": (
            f"{STYLE_PREFIX}. Close-up front-facing vintage brown leather suitcase latch with a "
            "decorative brass plate and blank recessed rectangular clasp frame in the center."
        ),
        "outputs": [
            ("ui_suitcase_lock.png", (140, 120)),
        ],
    },
]


def _raise_for_http_with_body(response: requests.Response) -> None:
    if not response.ok:
        raise RuntimeError(f"HTTP {response.status_code} from {response.url}: {response.text}")


def generate_image_from_minimax(prompt: str, size: str, api_key: str) -> tuple[bytes, str]:
    """Call MiniMax-H3-Image and return (raw_image_bytes, output_format)."""
    headers = {"Authorization": f"Bearer {api_key}"}
    payload = {
        "model": MINIMAX_MODEL_NAME,
        "prompt": prompt,
        "size": size,
        "n": 1,
        "response_format": "url",
    }

    response = requests.post(MINIMAX_API_URL, headers=headers, json=payload, timeout=600)
    _raise_for_http_with_body(response)

    result = response.json()
    ext = result.get("output_format", "png")
    data = result.get("data", [])
    if not data:
        raise RuntimeError(f"MiniMax API returned empty data: {result}")

    item = data[0]
    if "error" in item:
        raise RuntimeError(f"Image generation failed: {item['error'].get('message', item['error'])}")

    img_response = requests.get(item["url"], timeout=120)
    _raise_for_http_with_body(img_response)
    return img_response.content, ext


def generate_image_from_deepai(prompt: str, api_key: str) -> tuple[bytes, str]:
    """Call DeepAI text2img and return (raw_image_bytes, output_format)."""
    headers = {"api-key": api_key}
    data = {
        "text": prompt,
        "grid_size": "1",
        "width": "512",
        "height": "512",
    }

    response = requests.post(DEEPAI_API_URL, headers=headers, data=data, timeout=180)
    _raise_for_http_with_body(response)

    result = response.json()
    output_url = result.get("output_url")
    if not output_url:
        raise RuntimeError(f"DeepAI API returned no output_url: {result}")

    img_response = requests.get(output_url, timeout=120)
    _raise_for_http_with_body(img_response)
    ext = Path(output_url.split("?")[0]).suffix.lstrip(".") or "jpg"
    return img_response.content, ext


def _color_dist_sq(c1: tuple[int, int, int], c2: tuple[int, int, int]) -> int:
    return (c1[0] - c2[0]) ** 2 + (c1[1] - c2[1]) ** 2 + (c1[2] - c2[2]) ** 2


def _is_cyan_bg(rgb: tuple[int, int, int], bg: tuple[int, int, int], thresh_sq: int) -> bool:
    r, g, b = rgb
    if _color_dist_sq(rgb, bg) <= thresh_sq:
        return True
    # Catch trapped interior cyan holes and JPEG-blended cyan fringe around warm props
    return (b - r) > 42 and (g - r) > 32 and b > 120


def remove_flat_background(img: Image.Image, tolerance: int = 62) -> Image.Image:
    """Remove outer + trapped cyan background and clean 1px cyan JPEG fringe."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()

    corners = [px[0, 0][:3], px[w - 1, 0][:3], px[0, h - 1][:3], px[w - 1, h - 1][:3]]
    bg = tuple(sum(c[i] for c in corners) // 4 for i in range(3))
    thresh_sq = tolerance * tolerance

    visited = bytearray(w * h)
    queue: deque[tuple[int, int]] = deque()

    def try_push(x: int, y: int) -> None:
        idx = y * w + x
        if visited[idx]:
            return
        r, g, b, a = px[x, y]
        if a == 0 or _is_cyan_bg((r, g, b), bg, thresh_sq):
            visited[idx] = 1
            queue.append((x, y))

    for x in range(w):
        try_push(x, 0)
        try_push(x, h - 1)
    for y in range(h):
        try_push(0, y)
        try_push(w - 1, y)

    while queue:
        cx, cy = queue.popleft()
        px[cx, cy] = (0, 0, 0, 0)
        if cx > 0:
            try_push(cx - 1, cy)
        if cx + 1 < w:
            try_push(cx + 1, cy)
        if cy > 0:
            try_push(cx, cy - 1)
        if cy + 1 < h:
            try_push(cx, cy + 1)

    # Also clear trapped interior cyan holes (under handles, inside tassel ring, etc.)
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a > 0 and _is_cyan_bg((r, g, b), bg, thresh_sq):
                px[x, y] = (0, 0, 0, 0)

    # Clear 1px outer cyan-tinted anti-alias fringe bordering transparency
    fringe_coords: list[tuple[int, int]] = []
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            if (b - r) > 18 and (g - r) > 12:
                if any(
                    0 <= nx < w and 0 <= ny < h and px[nx, ny][3] == 0
                    for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1))
                ):
                    fringe_coords.append((x, y))
    for x, y in fringe_coords:
        px[x, y] = (0, 0, 0, 0)

    # Clear small disconnected corner watermarks (e.g., bottom-right sparkle) by keeping main components
    comp_visited = bytearray(w * h)
    min_pixels = max(64, (w * h) // 500)
    for sy in range(h):
        for sx in range(w):
            sidx = sy * w + sx
            if comp_visited[sidx] or px[sx, sy][3] == 0:
                continue
            comp_pixels: list[tuple[int, int]] = []
            cq: deque[tuple[int, int]] = deque([(sx, sy)])
            comp_visited[sidx] = 1
            while cq:
                x, y = cq.popleft()
                comp_pixels.append((x, y))
                for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                    if 0 <= nx < w and 0 <= ny < h:
                        nidx = ny * w + nx
                        if not comp_visited[nidx] and px[nx, ny][3] > 0:
                            comp_visited[nidx] = 1
                            cq.append((nx, ny))
            if len(comp_pixels) < min_pixels:
                for x, y in comp_pixels:
                    px[x, y] = (0, 0, 0, 0)

    return rgba


def fit_pixel_sprite(rgba: Image.Image, target_size: tuple[int, int]) -> Image.Image:
    """Crop transparent margins and fit centered into target_size with nearest-neighbor scaling."""
    bbox = rgba.getbbox()
    cropped = rgba.crop(bbox) if bbox else rgba

    tw, th = target_size
    cw, ch = cropped.size
    scale = min(tw / max(cw, 1), th / max(ch, 1))
    nw = max(1, round(cw * scale))
    nh = max(1, round(ch * scale))

    resized = cropped.resize((nw, nh), Image.Resampling.NEAREST)
    canvas = Image.new("RGBA", (tw, th), (0, 0, 0, 0))
    canvas.paste(resized, ((tw - nw) // 2, (th - nh) // 2), resized)
    return canvas


def find_existing_raw(asset_id: str, raw_dir: Path = RAW_DIR) -> Path | None:
    for ext in ("png", "jpg", "jpeg", "webp"):
        candidate = raw_dir / f"{asset_id}_raw.{ext}"
        if candidate.exists():
            return candidate
    return None


def process_raw_to_outputs(raw_path: Path, outputs: Iterable[tuple[str, tuple[int, int]]], tolerance: int) -> None:
    with Image.open(raw_path) as src:
        clean = remove_flat_background(src, tolerance=tolerance)
        for filename, size in outputs:
            out_path = SPRITES_DIR / filename
            sprite = fit_pixel_sprite(clean, size)
            sprite.save(out_path, format="PNG")
            print(f"  Saved sprite: {out_path.relative_to(REPO_ROOT)} ({size[0]}x{size[1]})")


def resolve_provider(requested: str) -> tuple[str, str]:
    deepai_key = os.environ.get("DEEPAI_API_KEY", "").strip()
    minimax_key = os.environ.get("MINIMAX_API_KEY", "").strip()
    if requested == "deepai" or (requested == "auto" and deepai_key):
        if not deepai_key:
            raise RuntimeError("DEEPAI_API_KEY environment variable is not set.")
        return "deepai", deepai_key
    if requested == "minimax" or (requested == "auto" and minimax_key):
        if not minimax_key:
            raise RuntimeError("MINIMAX_API_KEY environment variable is not set.")
        return "minimax", minimax_key
    raise RuntimeError(
        "No API key found. Set DEEPAI_API_KEY or MINIMAX_API_KEY before running."
    )


def main() -> int:
    parser = argparse.ArgumentParser(description="Generate Task 4 & 5 sprites using DeepAI or MiniMax.")
    parser.add_argument(
        "--task",
        choices=("4", "5", "all"),
        default="all",
        help="Which task sprites to generate/process (default: all).",
    )
    parser.add_argument(
        "--provider",
        choices=("auto", "deepai", "minimax"),
        default="auto",
        help="Image API provider (default: auto).",
    )
    parser.add_argument("--size", default="2720x1536", help="Generation size passed to MiniMax API.")
    parser.add_argument("--tolerance", type=int, default=62, help="Background color removal tolerance.")
    parser.add_argument(
        "--from-raw",
        action="store_true",
        help="Skip API calls and re-process raw images already in assets/sprites/raw_task*/.",
    )
    args = parser.parse_args()

    RAW_DIR_TASK4.mkdir(parents=True, exist_ok=True)
    RAW_DIR_TASK5.mkdir(parents=True, exist_ok=True)
    SPRITES_DIR.mkdir(parents=True, exist_ok=True)

    specs = []
    if args.task in ("4", "all"):
        specs.extend(TASK4_SPECS)
    if args.task in ("5", "all"):
        specs.extend(TASK5_SPECS)

    provider = ""
    api_key = ""
    if not args.from_raw:
        try:
            provider, api_key = resolve_provider(args.provider)
        except RuntimeError as exc:
            print(f"Error: {exc}", file=sys.stderr)
            return 1
        print(f"Using provider: {provider}")

    for spec in specs:
        asset_id = spec["id"]
        raw_dir = spec["raw_dir"]
        print(f"[{asset_id}]")
        if args.from_raw:
            raw_path = find_existing_raw(asset_id, raw_dir)
            if raw_path is None:
                print(f"  Skipped: no raw file found in {raw_dir}", file=sys.stderr)
                continue
        else:
            if provider == "deepai":
                raw_bytes, ext = generate_image_from_deepai(spec["prompt"], api_key)
            else:
                raw_bytes, ext = generate_image_from_minimax(spec["prompt"], args.size, api_key)
            raw_path = raw_dir / f"{asset_id}_raw.{ext}"
            raw_path.write_bytes(raw_bytes)
            print(f"  Downloaded raw: {raw_path.relative_to(REPO_ROOT)}")

        process_raw_to_outputs(raw_path, spec["outputs"], tolerance=args.tolerance)

    print("Task 4 & 5 sprite generation complete.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

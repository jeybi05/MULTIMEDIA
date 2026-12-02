"""EcoSort's admin-only, self-hosted waste object segmentation endpoint."""

import base64
import io
import os
from threading import Lock

import httpx
import numpy as np
import torch
from fastapi import FastAPI, HTTPException, Request
from fastapi.middleware.cors import CORSMiddleware
from PIL import Image, ImageOps, UnidentifiedImageError
from sam2.automatic_mask_generator import SAM2AutomaticMaskGenerator
from sam2.build_sam import build_sam2
from starlette.concurrency import run_in_threadpool


MAX_SOURCE_BYTES = 8 * 1024 * 1024
MAX_PIXELS = 8 * 1024 * 1024
MAX_DIMENSION = 4096
WORKING_DIMENSION = 512
MIME_FORMATS = {"image/jpeg": "JPEG", "image/png": "PNG", "image/webp": "WEBP"}

supabase_url = os.environ["ECOSORT_SUPABASE_URL"].rstrip("/")
publishable_key = os.environ["ECOSORT_SUPABASE_PUBLISHABLE_KEY"]
if not supabase_url.startswith("https://") or not publishable_key.startswith("sb_publishable_"):
    raise RuntimeError("Configure the HTTPS project URL and publishable key.")

device = os.environ.get("ECOSORT_SEGMENTER_DEVICE", "cuda")
model = build_sam2(
    "configs/sam2.1/sam2.1_hiera_t.yaml",
    os.environ["ECOSORT_SAM2_CHECKPOINT"],
    device=device,
)
segmenter = SAM2AutomaticMaskGenerator(
    model,
    points_per_side=20,
    points_per_batch=16,
    pred_iou_thresh=0.80,
    stability_score_thresh=0.88,
    box_nms_thresh=0.60,
)
capacity = Lock()
app = FastAPI(docs_url=None, redoc_url=None, openapi_url=None)
app.add_middleware(
    CORSMiddleware,
    allow_origins=[os.environ["ECOSORT_ADMIN_ORIGIN"]],
    allow_methods=["POST"],
    allow_headers=["Authorization", "Content-Type"],
)


async def require_waste_admin(request: Request):
    authorization = request.headers.get("authorization", "")
    if not authorization.startswith("Bearer ") or len(authorization) > 8192:
        raise HTTPException(401, "Sign in as an EcoSort administrator.")
    try:
        async with httpx.AsyncClient(timeout=5, follow_redirects=False) as client:
            response = await client.post(
                f"{supabase_url}/rest/v1/rpc/ecosort_waste_can_upload",
                headers={"apikey": publishable_key, "Authorization": authorization},
                json={},
            )
    except httpx.RequestError:
        raise HTTPException(503, "Admin authorization could not be checked.") from None
    if response.status_code != 200 or response.text.strip() != "true":
        raise HTTPException(403, "Waste Library editing is required.")


def find_objects(source, expected_format):
    try:
        with Image.open(io.BytesIO(source)) as original:
            width, height = original.size
            if (
                original.format != expected_format
                or getattr(original, "n_frames", 1) != 1
                or max(width, height) > MAX_DIMENSION
                or width * height > MAX_PIXELS
            ):
                raise ValueError
            image = ImageOps.exif_transpose(original).convert("RGB")
    except (ValueError, OSError, UnidentifiedImageError, Image.DecompressionBombError):
        raise HTTPException(422, "Use a supported still image within the size limits.") from None
    image.thumbnail((WORKING_DIMENSION, WORKING_DIMENSION), Image.Resampling.LANCZOS)
    pixels = image.width * image.height
    with torch.inference_mode():
        masks = segmenter.generate(np.asarray(image))
    ordered = sorted(
        (mask for mask in masks if 0.008 * pixels <= mask["area"] <= 0.80 * pixels),
        key=lambda mask: (
            mask["predicted_iou"] + mask["stability_score"],
            mask["area"],
        ),
        reverse=True,
    )
    objects = []
    for item in ordered[:5]:
        mask = Image.fromarray(np.asarray(item["segmentation"], dtype=np.uint8) * 255)
        bounds = mask.getbbox()
        if bounds is None:
            continue
        sprite = image.crop(bounds).convert("RGBA")
        # Keep clear pixels at the border even if the object fills its crop.
        padded = Image.new("RGBA", (sprite.width + 8, sprite.height + 8))
        padded.paste(sprite, (4, 4))
        alpha = Image.new("L", padded.size)
        alpha.paste(mask.crop(bounds), (4, 4))
        padded.putalpha(alpha)
        padded.thumbnail((WORKING_DIMENSION, WORKING_DIMENSION), Image.Resampling.LANCZOS)
        out = io.BytesIO()
        padded.save(out, format="PNG")
        objects.append(base64.b64encode(out.getvalue()).decode("ascii"))
    return objects


@app.post("/segment")
async def segment(request: Request):
    await require_waste_admin(request)
    expected_format = MIME_FORMATS.get(request.headers.get("content-type", ""))
    if expected_format is None:
        raise HTTPException(415, "Use JPG, PNG, or WebP.")
    if not capacity.acquire(blocking=False):
        raise HTTPException(429, "The segmenter is busy.")
    try:
        photo = bytearray()
        async for chunk in request.stream():
            if len(photo) + len(chunk) > MAX_SOURCE_BYTES:
                raise HTTPException(413, "Image exceeds 8 MiB.")
            photo.extend(chunk)
        return {"objects": await run_in_threadpool(find_objects, photo, expected_format)}
    finally:
        capacity.release()

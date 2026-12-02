# EcoSort waste object segmentation

This optional service runs Meta SAM 2.1 on EcoSort-controlled infrastructure.
It proposes up to five cutouts; the administrator chooses one and approves it
in Waste Library. The service preserves the selected photo pixels. Illustration
editing is a separate capability.

1. Provision a GPU host with adequate storage and install Python, PyTorch,
   TorchVision, and SAM 2 from the
   [official installation instructions](https://github.com/facebookresearch/sam2#installation).
   Download the SAM 2.1 Hiera Tiny checkpoint using the official checkpoint link.
   Install `fastapi`, `uvicorn`, `httpx`, and `pillow` into the same environment.
2. Set `ECOSORT_SAM2_CHECKPOINT`, `ECOSORT_SUPABASE_URL`,
   `ECOSORT_SUPABASE_PUBLISHABLE_KEY`, and `ECOSORT_ADMIN_ORIGIN` (the exact
   Web Admin HTTPS origin). CUDA is the default. CPU can be selected with
   `ECOSORT_SEGMENTER_DEVICE=cpu` for compatibility testing.
3. From this directory run `uvicorn app:app --host 127.0.0.1 --port 8080 --workers 1`.
   Put it behind your HTTPS reverse proxy. Limit request size to 8 MiB,
   enforce request and rate limits at the proxy, and exclude authorization headers
   and bodies from logs. Use the same Supabase project as Web Admin.
4. Give the Web build `--dart-define=ECOSORT_WASTE_SEGMENTER_URL=https://your-service/segment`.
   Verify admin authorization and a denied player request before enabling it in
   production. Test complicated photos including translucent and partially
   obscured specimens. Review every cutout for educational accuracy.

The service checks the existing Supabase Waste Library upload permission using
the requesting user's access token. It uses no service-role key and stores no
source images. Only a reviewed sprite is saved through the existing catalog
and Storage path. An unconfigured Web build still offers the local cutout tools.

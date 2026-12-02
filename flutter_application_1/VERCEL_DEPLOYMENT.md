# EcoSort Web Admin on Vercel

The Web Admin and public website share the Flutter build. Vercel serves its
static files. Authentication, Storage, and RPC requests go directly to the
existing `ecosort-dev` Supabase project.

## Prepare the build

Build from `flutter_application_1` with the project URL and public publishable
key supplied through a client-only Dart defines file. Use this output directory:

```powershell
flutter build web --release --output build/ecosort-shop-release --dart-define-from-file=web/supabase.local.json
Remove-Item -LiteralPath build/ecosort-shop-release/supabase.local.json -ErrorAction SilentlyContinue
node tool/prepare_vercel_web.mjs
```

The preparation script packages the Waste Library's ONNX Runtime, U²-Net-P
weights, and redistribution notices as static files. It verifies the hashes
before packaging. The browser loads these files only for automatic cutouts.
Photo processing runs in a worker on the administrator's device, and the
existing Supabase workflow still saves only the approved runtime sprite.

For local Chrome testing, run `node tool/stage_waste_model.mjs web/waste-model`
before launching Flutter. Treat `web/waste-model` as generated output.
For offline packaging, set `ECOSORT_WASTE_MODEL_CACHE` to a directory with
the seven matching files from a previous staging run.

Keep service-role keys, database passwords, and local configuration files out
of the upload. The configuration serves the precompiled output and revalidates
the Flutter bootstrap and app code. The existing `/#/admin/…` links use hash
routing and work from the root origin.

## After deployment approval

From `build/ecosort-shop-release`, link the intended Vercel project, then deploy
a preview with `npx vercel deploy`. Verify admin sign-in, catalog loading and
artwork previews on that URL. Check the configured Supabase redirect URLs if
email recovery or another redirect-based Auth flow is enabled. Promote the
verified build only after approval for production.

[Vercel Hobby](https://vercel.com/docs/plans/hobby) ·
[Vercel configuration](https://vercel.com/docs/project-configuration/vercel-json)

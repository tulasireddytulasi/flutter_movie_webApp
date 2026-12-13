# r2-upload-signer

Cloudflare Worker that hands out short-lived (15 min) upload URLs for the `celebrity-pics` R2 bucket.
The Flutter app never sees the R2 secret key: it asks this Worker for a signed URL, then `PUT`s the file straight to R2.

```
App --POST /sign (Appwrite JWT, filename, type, size)--> Worker --checks login with Appwrite
App <-- { uploadUrl, key, publicUrl } ------------------ Worker
App --PUT file bytes (same Content-Type) --------------> R2
```

## What it enforces

- Caller must be a signed-in Appwrite user (`Authorization: Bearer <JWT>`).
- Allowed types: JPEG, PNG, WebP, GIF, HEIC/HEIF (max 20 MB); MP4, MOV, WebM (max 200 MB).
- Objects are always stored under `celebs/` as `celebs/<uuid>-<cleaned-filename>`.
- `Content-Type` and `Content-Length` are part of the signature, so the upload must match the type and size that were approved.
- Browser calls are allowed only from origins in `ALLOWED_ORIGINS`. Mobile apps are not affected.

## One-time Cloudflare setup (dashboard)

1. **Bucket**: R2 Object Storage → make sure `celebrity-pics` exists (create it if not).
2. **API token**: R2 → Manage R2 API Tokens → Create API token
   - Permissions: **Object Read & Write**
   - Specify bucket: **celebrity-pics** only
   - Copy the **Access Key ID** and **Secret Access Key** (the secret is shown once). Do not commit them anywhere.
3. **Custom domain** (public viewing): bucket → Settings → Custom Domains → Connect Domain (e.g. `media.yourdomain.com`).
   The domain must use Cloudflare DNS. Then set `PUBLIC_BASE_URL` in `wrangler.toml` to `https://media.yourdomain.com`.
4. **CORS** (only needed for Flutter Web): bucket → Settings → CORS Policy → Add:

   ```json
   [
     {
       "AllowedOrigins": ["http://localhost:*", "https://your-web-app-domain.com"],
       "AllowedMethods": ["PUT", "GET"],
       "AllowedHeaders": ["Content-Type"],
       "MaxAgeSeconds": 3600
     }
   ]
   ```

   Add the same web origin to `ALLOWED_ORIGINS` in `wrangler.toml`.

## Deploy

Requires Node.js LTS.

```sh
cd cloudflare/r2-upload-signer
npm install
npx wrangler login                             # opens the browser
npx wrangler secret put R2_ACCESS_KEY_ID
npx wrangler secret put R2_SECRET_ACCESS_KEY
npx wrangler deploy
```

Type the `secret put` commands exactly as written. Wrangler then asks `Enter a secret value:` and only
then do you paste the key. Never put a key on the command line: the word after `secret put` becomes the
secret's visible name. Check with `npx wrangler secret list`, which should show exactly
`R2_ACCESS_KEY_ID` and `R2_SECRET_ACCESS_KEY`.

`deploy` prints the Worker URL, e.g. `https://r2-upload-signer.<your-subdomain>.workers.dev`.
Re-run `npx wrangler deploy` after editing `wrangler.toml` or `src/index.js`.

## Check it works

```sh
curl https://r2-upload-signer.<your-subdomain>.workers.dev/
# {"ok":true}

curl -X POST https://r2-upload-signer.<your-subdomain>.workers.dev/sign \
  -H "Content-Type: application/json" \
  -d '{"filename":"a.jpg","contentType":"image/jpeg","size":1000}'
# {"error":"Login required"}   <- expected without an Appwrite JWT
```

A full upload test needs a real Appwrite JWT, which the Flutter app will send.

Live logs: `npx wrangler tail`.

## Local development

Create `.dev.vars` (git-ignored) with your keys, then run `npm run dev`:

```
R2_ACCESS_KEY_ID=...
R2_SECRET_ACCESS_KEY=...
```

## API

`POST /sign`

Request headers: `Authorization: Bearer <Appwrite JWT>`, `Content-Type: application/json`

```json
{ "filename": "photo.jpg", "contentType": "image/jpeg", "size": 123456 }
```

Response `200`:

```json
{
  "uploadUrl": "https://<account>.r2.cloudflarestorage.com/celebrity-pics/celebs/...?X-Amz-...",
  "method": "PUT",
  "headers": { "Content-Type": "image/jpeg" },
  "key": "celebs/8f3c...-photo.jpg",
  "publicUrl": "https://media.yourdomain.com/celebs/8f3c...-photo.jpg",
  "expiresIn": 900
}
```

Then `PUT` the file bytes to `uploadUrl` with the same `Content-Type`. R2 returns `200` on success.

Errors are `{ "error": "..." }` with status `401` (not logged in), `400` (bad size), `413` (too large), `415` (type not allowed), `502` (Appwrite unreachable), or `500`.

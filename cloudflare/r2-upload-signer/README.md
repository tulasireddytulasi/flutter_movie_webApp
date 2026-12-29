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

## Blog publishing

The editor saves the Markdown body and details in the private `blog_drafts`
table. The `blog-publish` Appwrite Function checks the authenticated verified
user, calls `POST /publish-blog` on this Worker, and writes publication metadata
to the private `blog_posts` table using its ephemeral API key. The Worker
independently checks the user, draft ownership and revision before writing
`blog_files/<draftId>/v<revision>.json` in the `friday-movies` R2 bucket.
The JSON contains the Markdown body and publication details. Republishing the
same revision reuses the existing file; a changed revision gets a new file.
Both the Appwrite draft response and the resulting JSON are limited to 8 MiB.

To enable this feature:

1. Deploy this Worker with the `BLOG_BUCKET` binding and `APPWRITE_DATABASE_ID`
   from `wrangler.toml`, retaining the existing upload secrets and configuration.
   The binding targets the existing `friday-movies` bucket.
2. Create and deploy an Appwrite Function with ID `blog-publish`, a Node.js
   runtime with native `fetch`, entrypoint `src/main.js`, and source directory
   `appwrite/functions/blog-publish`. Grant its ephemeral key `rows.write` and
   allow execution by verified users. The Function uses Appwrite's built-in
   endpoint and project environment variables; its Worker URL and database ID
   currently target the configured project in `src/main.js`.
3. Keep `blog_posts` table-level permissions empty and row security enabled.
   The Function grants each author read access to their own metadata; writes go
   through the Function. `blog_drafts` must be configured for the existing
   owner-only draft workflow.
4. Test with a verified account and inspect the resulting metadata and R2
   object. A local Worker dry run does not verify deployment or permissions.

The bucket and its `cdn.thefridaymovies.com` domain are public. Publishing
makes the JSON publicly readable by URL, including older versions. R2 writes
and Appwrite metadata updates are not atomic: even a failed publication can
leave a public file, and the Worker endpoint can create such a file without
the metadata step. Do not publish content that must remain private. The app
confirms this before publishing.

These changes do not establish or guarantee a throughput target such as
100,000 requests per second; capacity, caching, quotas, and production load
testing require separate work.

## Public blog reader

The public reader requests published metadata from `GET /public-blogs` on the
Worker. The Worker calls the separate `blog-public` Appwrite Function, whose
ephemeral `rows.read` key can read the private table but whose code returns
only published rows and selected public fields. Metadata responses are cached
at each Cloudflare data center for 60 seconds; new publications or updates may
not appear immediately. The reader then fetches the referenced versioned JSON
from the R2 public domain and renders it with the existing Markdown parser.

To enable the reader:

1. Deploy a new Appwrite Function with ID `blog-public`, a Node.js runtime
   with native `fetch`, source directory `appwrite/functions/blog-public`,
   and entrypoint `src/main.js`. Grant its ephemeral key **only** `rows.read`
   and allow execution by `any`. Keep `blog_posts` private. The public Function
   can also be called directly, bypassing the Worker cache.
2. Redeploy this Worker to enable `/public-blogs`, preserving the existing
   upload and publishing configuration.
3. Ensure the R2 bucket CORS policy allows `GET` from the web app's origin.
   Deploy the updated Flutter web app.
4. Open a published post while signed out. Check the listing, direct link,
   Markdown body, and pagination; a local dry run cannot verify these services.

No public metadata is cached on error. The immutable R2 versions remain public
even if a post is unpublished, and the 60-second metadata cache is not an
immediate removal mechanism. Neither caching nor pagination guarantees a
specific throughput; benchmark the complete system, including cold-cache
traffic and Appwrite limits.

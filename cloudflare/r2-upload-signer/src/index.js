import { AwsV4Signer } from "aws4fetch";

const MB = 1024 * 1024;
const MAX_IMAGE_BYTES = 20 * MB;
const MAX_VIDEO_BYTES = 200 * MB;
const UPLOAD_URL_TTL_SECONDS = 900;

// Prefixes a client may choose when signing. Anything else falls back to
// env.KEY_PREFIX so folder layout stays server-controlled.
const ALLOWED_PREFIXES = new Set(["celebs/", "posters/", "people/", "blogs/", "feed/", "videos/"]);

// Allowed content types and their size limits. Anything else is rejected.
const ALLOWED_TYPES = {
  "image/jpeg": MAX_IMAGE_BYTES,
  "image/png": MAX_IMAGE_BYTES,
  "image/webp": MAX_IMAGE_BYTES,
  "image/gif": MAX_IMAGE_BYTES,
  "image/heic": MAX_IMAGE_BYTES,
  "image/heif": MAX_IMAGE_BYTES,
  "video/mp4": MAX_VIDEO_BYTES,
  "video/quicktime": MAX_VIDEO_BYTES,
  "video/webm": MAX_VIDEO_BYTES,
};

export default {
  async fetch(request, env) {
    const cors = corsHeaders(request, env);
    if (request.method === "OPTIONS") {
      return new Response(null, { status: cors ? 204 : 403, headers: cors ?? {} });
    }

    const url = new URL(request.url);
    try {
      if (request.method === "GET" && url.pathname === "/") {
        return json({ ok: true }, 200, cors);
      }
      if (request.method === "POST" && url.pathname === "/sign") {
        return json(await handleSign(request, env), 200, cors);
      }
      return json({ error: "Not found" }, 404, cors);
    } catch (error) {
      if (error instanceof HttpError) return json({ error: error.message }, error.status, cors);
      console.error("Unexpected error", error);
      return json({ error: "Internal error" }, 500, cors);
    }
  },
};

async function handleSign(request, env) {
  if (!env.R2_ACCESS_KEY_ID || !env.R2_SECRET_ACCESS_KEY) {
    throw new HttpError(500, "Upload service is not configured");
  }

  const user = await verifyAppwriteUser(request, env);

  const body = await request.json().catch(() => null);
  const filename = typeof body?.filename === "string" ? body.filename : "";
  const contentType = typeof body?.contentType === "string" ? body.contentType.toLowerCase() : "";
  const size = body?.size;
  const requestedPrefix = typeof body?.prefix === "string" ? body.prefix : "";
  const prefix = ALLOWED_PREFIXES.has(requestedPrefix) ? requestedPrefix : env.KEY_PREFIX;

  const maxBytes = ALLOWED_TYPES[contentType];
  if (!maxBytes) throw new HttpError(415, `File type not allowed: ${contentType || "unknown"}`);
  if (!Number.isInteger(size) || size <= 0) throw new HttpError(400, "A valid file size is required");
  if (size > maxBytes) throw new HttpError(413, `File too large. Limit is ${maxBytes / MB} MB`);

  const key = `${prefix}${crypto.randomUUID()}-${sanitizeFilename(filename)}`;
  const objectUrl = new URL(
    `https://${env.ACCOUNT_ID}.r2.cloudflarestorage.com/${env.BUCKET}/${encodeKey(key)}`,
  );
  objectUrl.searchParams.set("X-Amz-Expires", String(UPLOAD_URL_TTL_SECONDS));

  // allHeaders makes Content-Type and Content-Length part of the signature, so the
  // upload must use exactly the type and size validated above.
  const signer = new AwsV4Signer({
    method: "PUT",
    url: objectUrl.toString(),
    headers: { "Content-Type": contentType, "Content-Length": String(size) },
    accessKeyId: env.R2_ACCESS_KEY_ID,
    secretAccessKey: env.R2_SECRET_ACCESS_KEY,
    service: "s3",
    region: "auto",
    signQuery: true,
    allHeaders: true,
  });
  const signed = await signer.sign();

  console.log(`Signed upload for user ${user.$id}: ${key} (${contentType}, ${size} bytes)`);

  return {
    uploadUrl: signed.url.toString(),
    method: "PUT",
    headers: { "Content-Type": contentType },
    key,
    publicUrl: env.PUBLIC_BASE_URL ? `${env.PUBLIC_BASE_URL.replace(/\/+$/, "")}/${encodeKey(key)}` : null,
    expiresIn: UPLOAD_URL_TTL_SECONDS,
  };
}

// Accept only requests carrying a valid Appwrite JWT from a signed-in user.
async function verifyAppwriteUser(request, env) {
  const auth = request.headers.get("Authorization") ?? "";
  const jwt = auth.startsWith("Bearer ") ? auth.slice(7).trim() : "";
  if (!jwt) throw new HttpError(401, "Login required");

  const response = await fetch(`${env.APPWRITE_ENDPOINT}/account`, {
    headers: { "X-Appwrite-Project": env.APPWRITE_PROJECT_ID, "X-Appwrite-JWT": jwt },
  });
  if (response.status === 401) throw new HttpError(401, "Login expired. Please log in again");
  if (!response.ok) throw new HttpError(502, "Could not verify login");
  return response.json();
}

function sanitizeFilename(name) {
  const base = name.split(/[\\/]/).pop() ?? "";
  const cleaned = base
    .toLowerCase()
    .replace(/[^a-z0-9._-]+/g, "-")
    .replace(/-{2,}/g, "-")
    .replace(/-\./g, ".")
    .replace(/^[-.]+|[-.]+$/g, "");
  return (cleaned || "file").slice(-80);
}

function encodeKey(key) {
  return key.split("/").map(encodeURIComponent).join("/");
}

function corsHeaders(request, env) {
  const origin = request.headers.get("Origin");
  if (!origin) return {};
  const allowed = (env.ALLOWED_ORIGINS ?? "")
    .split(",")
    .map((value) => value.trim())
    .filter(Boolean)
    .some((pattern) => originMatches(origin, pattern));
  if (!allowed) return null;
  return {
    "Access-Control-Allow-Origin": origin,
    "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
    "Access-Control-Allow-Headers": "Authorization, Content-Type",
    "Access-Control-Max-Age": "86400",
    Vary: "Origin",
  };
}

function originMatches(origin, pattern) {
  if (pattern === origin) return true;
  if (!pattern.endsWith(":*")) return false;
  const prefix = pattern.slice(0, -1);
  return origin.startsWith(prefix) && /^\d+$/.test(origin.slice(prefix.length));
}

function json(data, status, cors) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "Content-Type": "application/json", ...(cors ?? {}) },
  });
}

class HttpError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

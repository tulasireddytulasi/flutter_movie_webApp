import { AwsV4Signer } from "aws4fetch";

const MB = 1024 * 1024;
const MAX_IMAGE_BYTES = 20 * MB;
const MAX_VIDEO_BYTES = 200 * MB;
const UPLOAD_URL_TTL_SECONDS = 900;
const MAX_BLOG_BYTES = 8 * MB;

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
  async fetch(request, env, ctx) {
    const url = new URL(request.url);
    const cors = url.pathname === "/public-blogs"
      ? { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Methods": "GET, OPTIONS" }
      : corsHeaders(request, env);
    if (request.method === "OPTIONS") {
      return new Response(null, { status: cors ? 204 : 403, headers: cors ?? {} });
    }

    try {
      if (request.method === "GET" && url.pathname === "/") {
        return json({ ok: true }, 200, cors);
      }
      if (request.method === "GET" && url.pathname === "/public-blogs") {
        return await publicBlogs(url, env, ctx);
      }
      if (request.method === "POST" && url.pathname === "/sign") {
        return json(await handleSign(request, env), 200, cors);
      }
      if (request.method === "POST" && url.pathname === "/publish-blog") {
        return json(await publishBlog(request, env), 200, cors);
      }
      return json({ error: "Not found" }, 404, cors);
    } catch (error) {
      if (error instanceof HttpError) return json({ error: error.message }, error.status, cors);
      console.error("Unexpected error", error);
      return json({ error: "Internal error" }, 500, cors);
    }
  },
};

async function publicBlogs(url, env, ctx) {
  if (!env.APPWRITE_ENDPOINT || !env.APPWRITE_PROJECT_ID) {
    throw new HttpError(500, "Blog reader is not configured");
  }
  const allowed = new Set(["slug", "cursor"]);
  for (const key of url.searchParams.keys()) {
    if (!allowed.has(key) || url.searchParams.getAll(key).length !== 1) {
      throw new HttpError(400, "Invalid request");
    }
  }
  const slug = url.searchParams.get("slug");
  const cursor = url.searchParams.get("cursor");
  if ((slug !== null && !/^[a-zA-Z0-9][a-zA-Z0-9._-]{0,239}$/.test(slug)) ||
      (cursor !== null && !/^[a-zA-Z0-9][a-zA-Z0-9._-]{0,35}$/.test(cursor)) ||
      (slug !== null && cursor !== null)) {
    throw new HttpError(400, "Invalid slug or cursor");
  }
  const cacheUrl = new URL(url.origin + url.pathname);
  if (slug !== null) cacheUrl.searchParams.set("slug", slug);
  if (cursor !== null) cacheUrl.searchParams.set("cursor", cursor);
  const cacheKey = new Request(cacheUrl.toString());
  const cached = await caches.default.match(cacheKey);
  if (cached) return cached;

  const response = await fetch(
    `${env.APPWRITE_ENDPOINT.replace(/\/+$/, "")}/functions/blog-public/executions`,
    {
      method: "POST",
      headers: {
        "X-Appwrite-Project": env.APPWRITE_PROJECT_ID,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        async: false,
        method: "POST",
        body: JSON.stringify(slug !== null ? { slug } : cursor !== null ? { cursor } : {}),
      }),
    },
  );
  if (!response.ok) throw new HttpError(502, "Could not load published blogs");
  const execution = await readJsonLimited(response, MAX_BLOG_BYTES, 502);
  if (execution.responseStatusCode === 404) {
    return json({ error: "Blog not found" }, 404, { "Access-Control-Allow-Origin": "*" });
  }
  if (execution.responseStatusCode !== 200 || typeof execution.responseBody !== "string") {
    throw new HttpError(502, "Could not load published blogs");
  }
  let data;
  try {
    data = JSON.parse(execution.responseBody);
  } catch {
    throw new HttpError(502, "Invalid blog metadata");
  }
  const result = json(data, 200, {
    "Access-Control-Allow-Origin": "*",
    "Cache-Control": "public, max-age=60",
  });
  ctx.waitUntil(caches.default.put(cacheKey, result.clone()).catch((error) => {
    console.error("Could not cache public blog metadata", error);
  }));
  return result;
}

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

async function publishBlog(request, env) {
  if (!env.BLOG_BUCKET || !env.APPWRITE_DATABASE_ID) {
    throw new HttpError(500, "Blog publishing is not configured");
  }
  const user = await verifyAppwriteUser(request, env);
  if (!user.emailVerification && !user.phoneVerification) {
    throw new HttpError(403, "A verified account is required");
  }
  const body = await readJsonLimited(request, 4096, 400);
  const { draftId, revision } = body ?? {};
  if (typeof draftId !== "string" ||
      !/^[a-zA-Z0-9][a-zA-Z0-9._-]{0,35}$/.test(draftId) ||
      !Number.isSafeInteger(revision) || revision < 1) {
    throw new HttpError(400, "A valid draft ID and revision are required");
  }

  const draftResponse = await fetch(
    `${env.APPWRITE_ENDPOINT}/tablesdb/${encodeURIComponent(env.APPWRITE_DATABASE_ID)}` +
      `/tables/blog_drafts/rows/${encodeURIComponent(draftId)}`,
    {
      headers: {
        "X-Appwrite-Project": env.APPWRITE_PROJECT_ID,
        "X-Appwrite-JWT": request.headers.get("Authorization").slice(7).trim(),
      },
    },
  );
  if (draftResponse.status === 401 || draftResponse.status === 403 || draftResponse.status === 404) {
    throw new HttpError(403, "Cannot access this draft");
  }
  if (!draftResponse.ok) throw new HttpError(502, "Could not read the draft");
  const draft = await readJsonLimited(draftResponse, MAX_BLOG_BYTES, 502);
  if (draft.$id !== draftId || draft.author_id !== user.$id) {
    throw new HttpError(403, "Cannot publish this draft");
  }
  if (draft.revision !== revision) {
    throw new HttpError(409, "The draft changed. Save it before publishing again");
  }
  if (typeof draft.title !== "string" || !draft.title.trim()) {
    throw new HttpError(400, "A title is required to publish");
  }
  if (typeof draft.markdown !== "string") {
    throw new HttpError(400, "The draft has no Markdown body");
  }
  const textField = (name) => {
    if (draft[name] == null) return "";
    if (typeof draft[name] !== "string") throw new HttpError(400, `Invalid ${name}`);
    return draft[name];
  };
  const words = draft.markdown.trim().match(/\S+/g)?.length ?? 0;
  const file = {
    schemaVersion: 1,
    postId: draftId,
    revision,
    publishedAt: new Date().toISOString(),
    author: { id: user.$id, name: typeof user.name === "string" ? user.name : "" },
    title: draft.title.trim(),
    category: textField("category"),
    coverUrl: textField("cover_url"),
    summary: textField("summary"),
    markdown: draft.markdown,
    readingTimeMinutes: Math.max(1, Math.ceil(words / 200)),
  };
  const key = `blog_files/${draftId}/v${revision}.json`;
  const contents = JSON.stringify(file);
  if (new TextEncoder().encode(contents).byteLength > MAX_BLOG_BYTES) {
    throw new HttpError(413, "Published JSON exceeds the 8 MiB limit");
  }
  const written = await env.BLOG_BUCKET.put(key, contents, {
    onlyIf: new Headers({ "If-None-Match": "*" }),
    httpMetadata: {
      contentType: "application/json; charset=utf-8",
      cacheControl: "public, max-age=31536000, immutable",
    },
  });
  if (written === null) {
    const existing = await env.BLOG_BUCKET.get(key);
    if (!existing || existing.size > MAX_BLOG_BYTES) {
      throw new HttpError(409, "The existing publication cannot be verified");
    }
    const saved = await readJsonLimited(existing, MAX_BLOG_BYTES, 502);
    if (saved.postId !== draftId || saved.revision !== revision || saved.author?.id !== user.$id) {
      throw new HttpError(409, "The publication version is already in use");
    }
    const { markdown: ignoredMarkdown, ...metadata } = saved;
    return { key, metadata };
  }
  const { markdown: ignoredMarkdown, ...metadata } = file;
  return { key, metadata };
}

async function readJsonLimited(source, limit, invalidStatus) {
  if (!source.body) throw new HttpError(invalidStatus, "A JSON body is required");
  const reader = source.body.getReader();
  const decoder = new TextDecoder();
  let bytes = 0;
  let text = "";
  for (;;) {
    const { done, value } = await reader.read();
    if (done) break;
    bytes += value.byteLength;
    if (bytes > limit) {
      await reader.cancel();
      throw new HttpError(413, `JSON exceeds the ${limit} byte limit`);
    }
    text += decoder.decode(value, { stream: true });
  }
  text += decoder.decode();
  try {
    return JSON.parse(text);
  } catch {
    throw new HttpError(invalidStatus, "Invalid JSON");
  }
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

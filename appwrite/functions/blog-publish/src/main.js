const DATABASE_ID = "6ae9d8f70009a29b3b5b";
const WORKER_URL = "https://r2-upload-signer.thefridaymovies.workers.dev/publish-blog";
const ID_PATTERN = /^[a-zA-Z0-9][a-zA-Z0-9._-]{0,35}$/;

class PublishError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

export async function publish({ body, headers, endpoint, projectId, transport = fetch }) {
  const jwt = headers["x-appwrite-user-jwt"];
  const userId = headers["x-appwrite-user-id"];
  const key = headers["x-appwrite-key"];
  if (!jwt || !userId) throw new PublishError(401, "Sign in to publish");
  if (!key || !endpoint || !projectId) throw new PublishError(500, "Publishing is not configured");
  const { draftId, revision } = body ?? {};
  if (typeof draftId !== "string" || !ID_PATTERN.test(draftId) ||
      !Number.isSafeInteger(revision) || revision < 1) {
    throw new PublishError(400, "A valid draft ID and revision are required");
  }

  const api = async (path, { admin = false, method = "GET", data, allowMissing = false } = {}) => {
    const response = await transport(`${endpoint.replace(/\/+$/, "")}${path}`, {
      method,
      headers: {
        "X-Appwrite-Project": projectId,
        [admin ? "X-Appwrite-Key" : "X-Appwrite-JWT"]: admin ? key : jwt,
        ...(data === undefined ? {} : { "Content-Type": "application/json" }),
      },
      ...(data === undefined ? {} : { body: JSON.stringify(data) }),
    });
    if (allowMissing && response.status === 404) return null;
    if (response.status === 401 || response.status === 403) {
      throw new PublishError(403, "You cannot access this publication");
    }
    if (response.status === 409) throw new PublishError(409, "Publication changed concurrently");
    if (!response.ok) throw new PublishError(502, `Appwrite request failed (${response.status})`);
    try {
      return await response.json();
    } catch {
      throw new PublishError(502, "Appwrite returned invalid JSON");
    }
  };

  const user = await api("/account");
  if (user.$id !== userId || !ID_PATTERN.test(userId) ||
      (!user.emailVerification && !user.phoneVerification)) {
    throw new PublishError(403, "A verified account is required");
  }
  const rowsPath = `/tablesdb/${encodeURIComponent(DATABASE_ID)}/tables/blog_posts/rows`;
  const rowPath = `${rowsPath}/${encodeURIComponent(draftId)}`;
  const expectedKey = `blog_files/${draftId}/v${revision}.json`;
  const current = await api(rowPath, { allowMissing: true });

  const alreadyPublished = (post) => {
    if (!post) return false;
    if (post.author_id !== userId) throw new PublishError(403, "You cannot publish this post");
    if (post.revision > revision) throw new PublishError(409, "A newer revision is already published");
    if (post.revision === revision) {
      if (post.content_file_key !== expectedKey) {
        throw new PublishError(409, "This publication revision has a different file");
      }
      return true;
    }
    return false;
  };
  if (alreadyPublished(current)) {
    return { key: expectedKey, revision, slug: current.slug, alreadyPublished: true };
  }

  const workerResponse = await transport(WORKER_URL, {
    method: "POST",
    headers: { Authorization: `Bearer ${jwt}`, "Content-Type": "application/json" },
    body: JSON.stringify({ draftId, revision }),
  });
  let published;
  try {
    published = await workerResponse.json();
  } catch {
    throw new PublishError(502, "The publishing Worker returned invalid JSON");
  }
  if (!workerResponse.ok) {
    const status = [400, 401, 403, 409, 413].includes(workerResponse.status)
      ? workerResponse.status
      : 502;
    throw new PublishError(status, typeof published.error === "string" ? published.error : "R2 publishing failed");
  }
  const metadata = published.metadata;
  if (published.key !== expectedKey || metadata?.postId !== draftId ||
      metadata.revision !== revision || metadata.author?.id !== userId ||
      typeof metadata.title !== "string" || !metadata.title ||
      typeof metadata.category !== "string" || typeof metadata.coverUrl !== "string" ||
      typeof metadata.summary !== "string" || typeof metadata.author.name !== "string" ||
      !Number.isSafeInteger(metadata.readingTimeMinutes) ||
      typeof metadata.publishedAt !== "string" || Number.isNaN(Date.parse(metadata.publishedAt))) {
    throw new PublishError(502, "The publishing Worker returned invalid metadata");
  }
  const slugBase = metadata.title.toLowerCase()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-+|-+$/g, "")
    .slice(0, 240 - draftId.length - 1)
    .replace(/-+$/g, "") || "post";
  const data = {
    slug: current?.slug ?? `${draftId}-${slugBase}`,
    status: "published",
    title: metadata.title,
    category: metadata.category,
    cover_url: metadata.coverUrl,
    summary: metadata.summary,
    author_id: userId,
    author_name: metadata.author.name,
    reading_time_minutes: metadata.readingTimeMinutes,
    published_at: current?.published_at ?? metadata.publishedAt,
    content_file_key: expectedKey,
    revision,
  };

  if (!current) {
    try {
      await api(rowsPath, {
        admin: true,
        method: "POST",
        data: { rowId: draftId, data, permissions: [`read("user:${userId}")`] },
      });
    } catch (error) {
      if (!(error instanceof PublishError) || error.status !== 409) throw error;
      const competing = await api(rowPath, { allowMissing: true });
      if (!alreadyPublished(competing)) throw error;
      return { key: expectedKey, revision, slug: competing.slug, alreadyPublished: true };
    }
  } else {
    const transaction = await api("/tablesdb/transactions", { admin: true, method: "POST", data: {} });
    try {
      await api(rowPath, {
        admin: true,
        method: "PATCH",
        data: { data, transactionId: transaction.$id },
      });
      const latest = await api(rowPath);
      if (latest.author_id !== userId || latest.revision !== current.revision ||
          latest.content_file_key !== current.content_file_key || latest.$updatedAt !== current.$updatedAt) {
        throw new PublishError(409, "Publication changed concurrently");
      }
      await api(`/tablesdb/transactions/${encodeURIComponent(transaction.$id)}`, {
        admin: true,
        method: "PATCH",
        data: { commit: true },
      });
    } catch (error) {
      try {
        await api(`/tablesdb/transactions/${encodeURIComponent(transaction.$id)}`, {
          admin: true,
          method: "PATCH",
          data: { rollback: true },
        });
      } catch (rollbackError) {
        console.error("Could not roll back publication transaction", rollbackError);
      }
      throw error;
    }
  }
  return { key: expectedKey, revision, slug: data.slug, alreadyPublished: false };
}

export default async ({ req, res, error }) => {
  try {
    if (req.method !== "POST") throw new PublishError(405, "Use POST to publish");
    const result = await publish({
      body: req.bodyJson,
      headers: req.headers,
      endpoint: process.env.APPWRITE_FUNCTION_API_ENDPOINT,
      projectId: process.env.APPWRITE_FUNCTION_PROJECT_ID,
    });
    return res.json(result, 200);
  } catch (failure) {
    if (failure instanceof PublishError) return res.json({ error: failure.message }, failure.status);
    error(`Publishing failed: ${failure instanceof Error ? failure.message : String(failure)}`);
    return res.json({ error: "Publishing failed. Please retry." }, 500);
  }
};

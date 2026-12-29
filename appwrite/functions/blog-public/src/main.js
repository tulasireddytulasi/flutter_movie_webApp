const DATABASE_ID = "6ae9d8f70009a29b3b5b";
const PAGE_SIZE = 20;
const ID_PATTERN = /^[a-zA-Z0-9][a-zA-Z0-9._-]{0,35}$/;
const SLUG_PATTERN = /^[a-zA-Z0-9][a-zA-Z0-9._-]{0,239}$/;

class PublicBlogError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

export async function readPublicBlogs({ body, key, endpoint, projectId, transport = fetch }) {
  if (!key || !endpoint || !projectId) {
    throw new PublicBlogError(500, "Blog reader is not configured");
  }
  if (!body || (body.slug != null && body.cursor != null)) {
    throw new PublicBlogError(400, "Invalid request");
  }
  const { slug, cursor } = body;
  if ((slug != null && (typeof slug !== "string" || !SLUG_PATTERN.test(slug))) ||
      (cursor != null && (typeof cursor !== "string" || !ID_PATTERN.test(cursor)))) {
    throw new PublicBlogError(400, "Invalid slug or cursor");
  }

  const query = [
    { method: "equal", attribute: "status", values: ["published"] },
    { method: "select", values: [
      "$id", "slug", "status", "title", "category", "cover_url", "summary", "author_name",
      "reading_time_minutes", "published_at", "content_file_key", "revision",
    ] },
  ];
  if (slug != null) {
    query.push({ method: "equal", attribute: "slug", values: [slug] });
    query.push({ method: "limit", values: [1] });
  } else {
    query.push({ method: "orderDesc", attribute: "published_at" });
    query.push({ method: "limit", values: [PAGE_SIZE + 1] });
    if (cursor != null) query.push({ method: "cursorAfter", values: [cursor] });
  }
  const url = new URL(
    `${endpoint.replace(/\/+$/, "")}/tablesdb/${encodeURIComponent(DATABASE_ID)}/tables/blog_posts/rows`,
  );
  for (const item of query) url.searchParams.append("queries[]", JSON.stringify(item));
  url.searchParams.set("total", "false");
  const response = await transport(url.toString(), {
    headers: { "X-Appwrite-Project": projectId, "X-Appwrite-Key": key },
  });
  if (!response.ok) throw new PublicBlogError(502, "Could not load published blogs");
  const result = await response.json();
  if (!Array.isArray(result.rows)) throw new PublicBlogError(502, "Invalid blog metadata");

  const toPost = (row) => {
    if (row.status !== "published" ||
        !ID_PATTERN.test(row.$id ?? "") || !SLUG_PATTERN.test(row.slug ?? "") ||
        typeof row.title !== "string" || !row.title ||
        typeof row.published_at !== "string" || Number.isNaN(Date.parse(row.published_at)) ||
        !Number.isSafeInteger(row.revision) || row.revision < 1 ||
        row.content_file_key !== `blog_files/${row.$id}/v${row.revision}.json`) {
      throw new PublicBlogError(502, "Invalid blog metadata");
    }
    for (const field of ["category", "cover_url", "summary", "author_name"]) {
      if (row[field] != null && typeof row[field] !== "string") {
        throw new PublicBlogError(502, "Invalid blog metadata");
      }
    }
    if (row.reading_time_minutes != null &&
        (!Number.isSafeInteger(row.reading_time_minutes) || row.reading_time_minutes < 1)) {
      throw new PublicBlogError(502, "Invalid blog metadata");
    }
    return {
      id: row.$id,
      slug: row.slug,
      title: row.title,
      category: row.category ?? "",
      coverUrl: row.cover_url ?? "",
      summary: row.summary ?? "",
      authorName: row.author_name ?? "",
      readingTimeMinutes: row.reading_time_minutes,
      publishedAt: row.published_at,
      contentFileKey: row.content_file_key,
      revision: row.revision,
    };
  };
  if (slug != null) {
    if (!result.rows.length) throw new PublicBlogError(404, "Blog not found");
    if (result.rows[0].slug !== slug) throw new PublicBlogError(502, "Invalid blog metadata");
    return { post: toPost(result.rows[0]) };
  }
  const rows = result.rows.slice(0, PAGE_SIZE);
  return {
    posts: rows.map(toPost),
    nextCursor: result.rows.length > PAGE_SIZE ? rows[rows.length - 1].$id : null,
  };
}

export default async ({ req, res, error }) => {
  try {
    if (req.method !== "POST") throw new PublicBlogError(405, "Use POST");
    const result = await readPublicBlogs({
      body: req.bodyJson,
      key: req.headers["x-appwrite-key"],
      endpoint: process.env.APPWRITE_FUNCTION_API_ENDPOINT,
      projectId: process.env.APPWRITE_FUNCTION_PROJECT_ID,
    });
    return res.json(result, 200);
  } catch (failure) {
    if (failure instanceof PublicBlogError) {
      return res.json({ error: failure.message }, failure.status);
    }
    error(`Could not load published blogs: ${failure instanceof Error ? failure.message : String(failure)}`);
    return res.json({ error: "Could not load published blogs" }, 502);
  }
};

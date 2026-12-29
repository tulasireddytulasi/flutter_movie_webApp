import test from "node:test";
import assert from "node:assert/strict";

import { readPublicBlogs } from "../src/main.js";

function row(index) {
  return {
    $id: `draft-${index}`,
    slug: `draft-${index}-title`,
    status: "published",
    title: `Title ${index}`,
    category: "Film",
    cover_url: "",
    summary: "Summary",
    author_name: "Author",
    author_id: "private-author-id",
    reading_time_minutes: 2,
    published_at: "2026-12-30T00:00:00.000Z",
    content_file_key: `blog_files/draft-${index}/v1.json`,
    revision: 1,
  };
}

function fixture(rows) {
  let queries;
  const run = (body) => readPublicBlogs({
    body,
    key: "ephemeral",
    endpoint: "https://appwrite.example/v1",
    projectId: "project",
    transport: async (url, options) => {
      queries = new URL(url).searchParams.getAll("queries[]").map(JSON.parse);
      assert.equal(options.headers["X-Appwrite-Key"], "ephemeral");
      return Response.json({ rows });
    },
  });
  return { run, get queries() { return queries; } };
}

test("lists only published fields and returns a cursor for additional posts", async () => {
  const f = fixture(Array.from({ length: 21 }, (_, index) => row(index)));
  const page = await f.run({});
  assert.equal(page.posts.length, 20);
  assert.equal(page.nextCursor, "draft-19");
  assert.equal("author_id" in page.posts[0], false);
  assert.ok(f.queries.some((q) => q.method === "equal" &&
    q.attribute === "status" && q.values[0] === "published"));
  assert.ok(f.queries.some((q) => q.method === "orderDesc" && q.attribute === "published_at"));
  await f.run({ cursor: "draft-19" });
  assert.ok(f.queries.some((q) => q.method === "cursorAfter" && q.values[0] === "draft-19"));
});

test("uses the full slug, rejects missing posts, and validates object keys", async () => {
  const f = fixture([row(1)]);
  assert.equal((await f.run({ slug: "draft-1-title" })).post.slug, "draft-1-title");
  assert.ok(f.queries.some((q) => q.attribute === "slug" && q.values[0] === "draft-1-title"));
  await assert.rejects(f.run({ slug: "draft-2-title" }), /Invalid blog metadata/);
  await assert.rejects(fixture([]).run({ slug: "missing" }), /Blog not found/);
  const wrongKey = { ...row(1), content_file_key: "other.json" };
  await assert.rejects(fixture([wrongKey]).run({}), /Invalid blog metadata/);
  await assert.rejects(
    fixture([{ ...row(1), status: "unpublished" }]).run({}),
    /Invalid blog metadata/,
  );
});

test("rejects malformed or mixed requests", async () => {
  const f = fixture([]);
  await assert.rejects(f.run({ slug: "../bad" }), /Invalid slug or cursor/);
  await assert.rejects(f.run({ slug: "slug", cursor: "draft" }), /Invalid request/);
});

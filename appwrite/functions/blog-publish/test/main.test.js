import test from "node:test";
import assert from "node:assert/strict";

import { publish } from "../src/main.js";

function fixture() {
  let post = null;
  let staged = null;
  let raceOnStage = false;
  let workerCalls = 0;
  let rolledBack = false;
  let permissions;
  let workerStatus = 200;
  let commitConflict = false;
  const user = { $id: "author", name: "Author", emailVerification: true };
  const transport = async (url, options = {}) => {
    const method = options.method ?? "GET";
    if (url.endsWith("/account")) return Response.json(user);
    if (url.endsWith("/publish-blog")) {
      workerCalls++;
      if (workerStatus !== 200) {
        return Response.json({ error: "R2 unavailable" }, { status: workerStatus });
      }
      const request = JSON.parse(options.body);
      return Response.json({
        key: `blog_files/${request.draftId}/v${request.revision}.json`,
        metadata: {
          postId: request.draftId,
          revision: request.revision,
          title: request.revision === 1 ? "Original Title" : "Changed Title",
          category: "Film",
          coverUrl: "",
          summary: "Summary",
          author: { id: "author", name: "Author" },
          readingTimeMinutes: 2,
          publishedAt: `2026-12-${request.revision}9T10:00:00.000Z`,
        },
      });
    }
    if (url.endsWith("/tablesdb/transactions") && method === "POST") {
      return Response.json({ $id: "tx" });
    }
    if (url.endsWith("/tablesdb/transactions/tx") && method === "PATCH") {
      const request = JSON.parse(options.body);
      if (request.rollback) rolledBack = true;
      if (request.commit && commitConflict) {
        return Response.json({ error: "conflict" }, { status: 409 });
      }
      if (request.commit) post = { ...staged, $updatedAt: "updated" };
      return Response.json({ $id: "tx" });
    }
    if (url.endsWith("/tables/blog_posts/rows") && method === "POST") {
      const request = JSON.parse(options.body);
      permissions = request.permissions;
      post = { ...request.data, $updatedAt: "created" };
      return Response.json(post);
    }
    if (url.endsWith("/tables/blog_posts/rows/draft1") && method === "PATCH") {
      staged = JSON.parse(options.body).data;
      if (raceOnStage) {
        post = {
          ...post,
          revision: 3,
          content_file_key: "blog_files/draft1/v3.json",
          $updatedAt: "concurrent",
        };
      }
      return Response.json(staged);
    }
    if (url.endsWith("/tables/blog_posts/rows/draft1")) {
      return post ? Response.json(post) : Response.json({ error: "not found" }, { status: 404 });
    }
    throw new Error(`Unexpected request: ${method} ${url}`);
  };
  const run = (revision) => publish({
    body: { draftId: "draft1", revision },
    headers: {
      "x-appwrite-user-jwt": "test-jwt",
      "x-appwrite-user-id": "author",
      "x-appwrite-key": "test-ephemeral-key",
    },
    endpoint: "https://appwrite.example/v1",
    projectId: "project",
    transport,
  });
  return {
    run,
    user,
    get post() { return post; },
    get permissions() { return permissions; },
    get workerCalls() { return workerCalls; },
    get rolledBack() { return rolledBack; },
    set raceOnStage(value) { raceOnStage = value; },
    set workerStatus(value) { workerStatus = value; },
    set commitConflict(value) { commitConflict = value; },
  };
}

test("publishes new revisions with private metadata and a stable slug", async () => {
  const f = fixture();
  const first = await f.run(1);
  assert.equal(first.key, "blog_files/draft1/v1.json");
  assert.equal(first.alreadyPublished, false);
  assert.deepEqual(f.permissions, ['read("user:author")']);
  const originalDate = f.post.published_at;
  const originalSlug = f.post.slug;
  assert.equal(originalSlug, "draft1-original-title");

  const second = await f.run(2);
  assert.equal(second.key, "blog_files/draft1/v2.json");
  assert.equal(f.post.slug, originalSlug);
  assert.equal(f.post.published_at, originalDate);
  assert.equal(f.post.title, "Changed Title");
  assert.equal(f.post.revision, 2);
});

test("same-revision retries are idempotent and older revisions cannot replace newer ones", async () => {
  const f = fixture();
  await f.run(1);
  assert.equal((await f.run(1)).alreadyPublished, true);
  assert.equal(f.workerCalls, 1);
  await f.run(2);
  await assert.rejects(f.run(1), /newer revision/i);
  assert.equal(f.post.content_file_key, "blog_files/draft1/v2.json");
});

test("refuses unverified users before writing files or metadata", async () => {
  const f = fixture();
  f.user.emailVerification = false;
  await assert.rejects(f.run(1), /verified account/i);
  assert.equal(f.workerCalls, 0);
  assert.equal(f.post, null);
});

test("rolls back if the post changes while the update is staged", async () => {
  const f = fixture();
  await f.run(1);
  f.raceOnStage = true;
  await assert.rejects(f.run(2), /changed concurrently/i);
  assert.equal(f.rolledBack, true);
  assert.equal(f.post.content_file_key, "blog_files/draft1/v3.json");
});

test("does not update metadata when the Worker fails", async () => {
  const f = fixture();
  await f.run(1);
  f.workerStatus = 502;
  await assert.rejects(f.run(2), /R2 unavailable/);
  assert.equal(f.post.content_file_key, "blog_files/draft1/v1.json");
});

test("rolls back an Appwrite commit conflict", async () => {
  const f = fixture();
  await f.run(1);
  f.commitConflict = true;
  await assert.rejects(f.run(2), /concurrently/);
  assert.equal(f.rolledBack, true);
  assert.equal(f.post.content_file_key, "blog_files/draft1/v1.json");
});

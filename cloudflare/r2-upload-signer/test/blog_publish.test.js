import test from "node:test";
import assert from "node:assert/strict";

import worker from "../src/index.js";

function bucket() {
  const files = new Map();
  return {
    files,
    async put(key, value, options) {
      assert.equal(options.onlyIf.get("If-None-Match"), "*");
      if (files.has(key)) return null;
      files.set(key, { value, options });
      return {};
    },
    async get(key) {
      const file = files.get(key);
      if (!file) return null;
      return {
        size: new TextEncoder().encode(file.value).length,
        body: new Response(file.value).body,
      };
    },
  };
}

function setup({ verified = true, author = "author", revision = 1 } = {}) {
  const originalFetch = globalThis.fetch;
  const data = {
    $id: "draft-1",
    author_id: author,
    revision,
    title: "Test post",
    category: "Film",
    cover_url: "",
    summary: "Summary",
    markdown: "Original body",
  };
  globalThis.fetch = async (url) => {
    if (url.endsWith("/account")) {
      return Response.json({
        $id: "author",
        name: "Author",
        emailVerification: verified,
        phoneVerification: false,
      });
    }
    return Response.json(data);
  };
  const storage = bucket();
  const env = {
    BLOG_BUCKET: storage,
    APPWRITE_ENDPOINT: "https://appwrite.example/v1",
    APPWRITE_PROJECT_ID: "project",
    APPWRITE_DATABASE_ID: "database",
  };
  const publish = (requestedRevision = revision) => worker.fetch(
    new Request("https://worker.example/publish-blog", {
      method: "POST",
      headers: { Authorization: "Bearer test-jwt", "Content-Type": "application/json" },
      body: JSON.stringify({ draftId: "draft-1", revision: requestedRevision }),
    }),
    env,
  );
  return { data, storage, publish, restore: () => { globalThis.fetch = originalFetch; } };
}

test("publishes immutable versioned JSON and reuses an existing revision", async () => {
  const fixture = setup();
  try {
    const first = await fixture.publish();
    assert.equal(first.status, 200);
    const result = await first.json();
    assert.equal(result.key, "blog_files/draft-1/v1.json");
    const stored = JSON.parse(fixture.storage.files.get(result.key).value);
    assert.equal(stored.markdown, "Original body");
    assert.equal(result.metadata.title, stored.title);
    assert.equal("markdown" in result.metadata, false);
    assert.equal(fixture.storage.files.get(result.key).options.httpMetadata.cacheControl,
      "public, max-age=31536000, immutable");

    fixture.data.markdown = "Changed without a revision change";
    const retry = await (await fixture.publish()).json();
    assert.equal(retry.key, result.key);
    assert.equal(JSON.parse(fixture.storage.files.get(result.key).value).markdown, "Original body");
    assert.equal(fixture.storage.files.size, 1);
    fixture.data.revision = 2;
    const next = await (await fixture.publish(2)).json();
    assert.equal(next.key, "blog_files/draft-1/v2.json");
    assert.equal(fixture.storage.files.size, 2);
  } finally {
    fixture.restore();
  }
});

test("rejects unverified users, other authors, and stale revisions", async () => {
  for (const [options, requestedRevision, expected] of [
    [{ verified: false }, 1, 403],
    [{ author: "someone-else" }, 1, 403],
    [{ revision: 2 }, 1, 409],
  ]) {
    const fixture = setup(options);
    try {
      const response = await fixture.publish(requestedRevision);
      assert.equal(response.status, expected);
      assert.equal(fixture.storage.files.size, 0);
    } finally {
      fixture.restore();
    }
  }
});

test("rejects invalid and oversized publication data", async () => {
  const fixture = setup();
  try {
    fixture.data.title = "";
    assert.equal((await fixture.publish()).status, 400);
    fixture.data.title = "Title";
    fixture.data.markdown = "x".repeat(8 * 1024 * 1024);
    assert.equal((await fixture.publish()).status, 413);
    assert.equal(fixture.storage.files.size, 0);
  } finally {
    fixture.restore();
  }
});

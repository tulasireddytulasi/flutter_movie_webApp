import test from "node:test";
import assert from "node:assert/strict";

import worker from "../src/index.js";

test("caches public metadata separately by slug and cursor", async () => {
  const originalFetch = globalThis.fetch;
  const originalCaches = globalThis.caches;
  const stored = new Map();
  let calls = 0;
  globalThis.caches = {
    default: {
      async match(request) { return stored.get(request.url)?.clone(); },
      async put(request, response) { stored.set(request.url, response); },
    },
  };
  globalThis.fetch = async (url, options) => {
    calls++;
    const execution = JSON.parse(options.body);
    assert.equal(url, "https://appwrite.example/v1/functions/blog-public/executions");
    return Response.json({
      responseStatusCode: 200,
      responseBody: JSON.stringify({ request: JSON.parse(execution.body) }),
    });

  };
  const env = {
    APPWRITE_ENDPOINT: "https://appwrite.example/v1",
    APPWRITE_PROJECT_ID: "project",
  };
  const pending = [];
  const ctx = { waitUntil(promise) { pending.push(promise); } };
  const get = (query = "") => worker.fetch(
    new Request(`https://worker.example/public-blogs${query}`, {
      headers: { Origin: "https://reader.example" },
    }),
    env,
    ctx,
  );
  try {
    const first = await get();
    assert.equal(first.status, 200);
    assert.equal(first.headers.get("Access-Control-Allow-Origin"), "*");
    await Promise.all(pending);
    await get();
    assert.equal(calls, 1);
    await get("?slug=draft-1-title");
    await get("?cursor=draft-1");
    assert.equal(calls, 3);
    assert.equal((await get("?slug=bad%2Fslug")).status, 400);
    assert.equal((await get("?slug=a&slug=b")).status, 400);
    assert.equal(calls, 3);
  } finally {
    globalThis.fetch = originalFetch;
    globalThis.caches = originalCaches;
  }
});

test("does not cache missing posts or upstream errors", async () => {
  const originalFetch = globalThis.fetch;
  const originalCaches = globalThis.caches;
  let status = 404;
  let writes = 0;
  globalThis.caches = {
    default: {
      async match() { return undefined; },
      async put() { writes++; },
    },
  };
  globalThis.fetch = async () => Response.json({
    responseStatusCode: status,
    responseBody: JSON.stringify({ error: "Not found" }),
  });
  const env = {
    APPWRITE_ENDPOINT: "https://appwrite.example/v1",
    APPWRITE_PROJECT_ID: "project",
  };
  const ctx = { waitUntil() { throw new Error("An error must not be cached"); } };
  const request = () => new Request("https://worker.example/public-blogs?slug=missing");
  try {
    assert.equal((await worker.fetch(request(), env, ctx)).status, 404);
    status = 500;
    assert.equal((await worker.fetch(request(), env, ctx)).status, 502);
    assert.equal(writes, 0);
  } finally {
    globalThis.fetch = originalFetch;
    globalThis.caches = originalCaches;
  }
});

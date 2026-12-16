import assert from "node:assert/strict";
import test from "node:test";

import { createZowServer, requestDeploy, requestShell, validateProject } from "../server.mjs";

const env = { Z_PLATFORM_WORKSPACE_RUNTIME_URL: "http://runtime", Z_PLATFORM_SERVICE_TOKEN: "service-token", ZOW_OPERATOR_TOKEN: "operator-secret" };

async function request(server, path, options = {}) {
  await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));
  const { port } = server.address();
  try {
    return await fetch(`http://127.0.0.1:${port}${path}`, options);
  } finally {
    await new Promise((resolve, reject) => server.close((error) => error ? reject(error) : resolve()));
  }
}

test("health reports runtime configuration", async () => {
  const response = await request(createZowServer({ env }), "/health");
  assert.deepEqual(await response.json(), { status: "ok", service: "zow", runtime_configured: true });
});

test("project validation is forwarded to workspace runtime", async () => {
  const calls = [];
  const result = await validateProject({ project_id: "project-1", files: [] }, env, async (url, options) => {
    calls.push({ url, options });
    return Response.json({ status: "validated" });
  });
  assert.equal(result.status, "validated");
  assert.equal(calls[0].url, "http://runtime/v1/projects/validate");
  assert.equal(calls[0].options.headers.Authorization, "Bearer service-token");
});

test("shell and deploy are only requests to runtime with approval payloads", async () => {
  const calls = [];
  const fetchImpl = async (url, options) => {
    calls.push({ url, body: JSON.parse(options.body) });
    return Response.json({ status: "accepted" }, { status: 202 });
  };
  await requestShell({ command: "npm test", approval: { state: "approved", grants: ["shell"] } }, env, fetchImpl);
  await requestDeploy({ target: "staging", approval: { state: "approved", grants: ["deploy"] } }, env, fetchImpl);
  assert.ok(calls[0].url.endsWith("/v1/shell"));
  assert.ok(calls[1].url.endsWith("/v1/deploy"));
});

test("API propagates runtime rejection without local execution", async () => {
  const server = createZowServer({
    env,
    fetchImpl: async () => Response.json({ error: "shell requires explicit approval" }, { status: 403 }),
  });
  const response = await request(server, "/api/shell", {
    method: "POST",
    headers: { Authorization: "Bearer operator-secret", "Content-Type": "application/json" },
    body: JSON.stringify({ command: "npm test" }),
  });
  assert.equal(response.status, 400);
  assert.deepEqual(await response.json(), { error: "shell requires explicit approval" });
});

test("API enforces ZOW_OPERATOR_TOKEN when configured", async () => {
  const gatedEnv = { ...env, ZOW_OPERATOR_TOKEN: "operator-secret" };
  const server = createZowServer({
    env: gatedEnv,
    fetchImpl: async () => Response.json({ status: "validated" }),
  });
  const unauth = await request(server, "/api/projects/validate", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ project_id: "p1", files: [] }),
  });
  assert.equal(unauth.status, 401);

  const authed = await request(createZowServer({
    env: gatedEnv,
    fetchImpl: async () => Response.json({ status: "validated" }),
  }), "/api/projects/validate", {
    method: "POST",
    headers: { Authorization: "Bearer operator-secret", "Content-Type": "application/json" },
    body: JSON.stringify({ project_id: "p1", files: [] }),
  });
  assert.equal(authed.status, 200);
});


test("API fails closed when operator token configuration is missing", async () => {
  let forwarded = false;
  const server = createZowServer({
    env: { Z_PLATFORM_WORKSPACE_RUNTIME_URL: "http://runtime", Z_PLATFORM_SERVICE_TOKEN: "service-token" },
    fetchImpl: async () => {
      forwarded = true;
      return Response.json({ status: "unexpected" });
    },
  });
  const response = await request(server, "/api/projects/validate", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ project_id: "p1", files: [] }),
  });
  assert.equal(response.status, 401);
  assert.deepEqual(await response.json(), { error: "Unauthorized" });
  assert.equal(forwarded, false);
});

test("API rejects an incorrect operator token without forwarding", async () => {
  let forwarded = false;
  const server = createZowServer({
    env,
    fetchImpl: async () => {
      forwarded = true;
      return Response.json({ status: "unexpected" });
    },
  });
  const response = await request(server, "/api/deploy", {
    method: "POST",
    headers: { Authorization: "Bearer wrong-token", "Content-Type": "application/json" },
    body: JSON.stringify({ target: "staging" }),
  });
  assert.equal(response.status, 401);
  assert.equal(forwarded, false);
});

import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import { fileURLToPath } from "node:url";
import test from "node:test";

const packagePath = fileURLToPath(new URL("../../package.json", import.meta.url));
const workflowPaths = [
  "../../../../.github/workflows/zarvis.yml",
  "../../.github/workflows/ci.yml",
  "../../.github/workflows/validate.yml",
  "../../.github/workflows/deploy-zeaz-web.yml",
  "../../.github/workflows/codeql.yml",
  "../../.github/workflows/phase6-external-suite.yml",
  "../../.github/workflows/final-release-readiness.yml",
].map((path) => fileURLToPath(new URL(path, import.meta.url)));

test("Z.A.R.V.I.S. pins a patched pnpm release", async () => {
  const pkg = JSON.parse(await readFile(packagePath, "utf8"));
  assert.equal(pkg.packageManager, "pnpm@11.28.5");
});

test("every Z.A.R.V.I.S. workflow pins the patched pnpm release", async () => {
  for (const path of workflowPaths) {
    const workflow = await readFile(path, "utf8");
    assert.match(
      workflow,
      /pnpm\/action-setup@[0-9a-f]{40}[\s\S]{0,180}?version:\s*["']?11\.28\.5/,
      path,
    );
  }
});

test("OIDC and attestation permissions are limited to the SBOM job", async () => {
  const validateWorkflow = await readFile(workflowPaths[2], "utf8");
  const topLevelPermissions = validateWorkflow.split("jobs:", 1)[0];
  assert.match(topLevelPermissions, /permissions:\s*\n  contents: read\s*\n/);
  assert.doesNotMatch(topLevelPermissions, /id-token:\s*write|attestations:\s*write/);
  const sbomJob = validateWorkflow.match(/  sbom:\s*\n([\s\S]*?)(?=\n  [a-z0-9_-]+:\s*\n|$)/);
  assert.ok(sbomJob, "SBOM job must exist");
  assert.match(sbomJob[1], /id-token:\s*write/);
  assert.match(sbomJob[1], /attestations:\s*write/);
});

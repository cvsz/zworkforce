import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import { fileURLToPath } from "node:url";
import test from "node:test";

const packagePath = fileURLToPath(new URL("../../package.json", import.meta.url));
const workflowPaths = [
  "../../../.github/workflows/zarvis.yml",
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
      /pnpm\/action-setup@[0-9a-f]{40}[\s\S]{0,180}?version:\s*["\x27]?11\.28\.5/,
      path,
    );
  }
});

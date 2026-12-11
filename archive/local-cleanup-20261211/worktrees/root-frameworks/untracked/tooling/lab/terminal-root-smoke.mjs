#!/usr/bin/env node

import { spawnSync } from "node:child_process";
import { fileURLToPath } from "node:url";

const repository = fileURLToPath(new URL("../../", import.meta.url));
const probe = fileURLToPath(new URL("./dsh_terminal_probe.dart", import.meta.url));
const result = spawnSync(
  "/home/rakan/dev/flutter/bin/dart",
  ["--packages=app/.dart_tool/package_config.json", "run", probe],
  { cwd: repository, env: process.env, stdio: "inherit" },
);
process.exit(result.status ?? 1);

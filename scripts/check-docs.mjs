#!/usr/bin/env node
/**
 * @file check-docs.mjs
 * @description Validates relative links and heading anchors in the parent repository's
 * Markdown files so documentation never points at missing files or sections.
 * @author ChamathDilshanC
 * @created 2026-12-24
 * @lastModified 2026-12-24
 * @module scripts/check-docs
 */

import { readFileSync, readdirSync, statSync, existsSync } from "node:fs";
import { dirname, join, relative, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), "..");

// Submodules own their docs and are validated in their own repositories.
const SKIP_DIRS = new Set([".git", "node_modules", "apps", "services", ".github", "supabase"]);

/**
 * Recursively collects Markdown files under a directory.
 * @param dir - Absolute directory to scan.
 * @returns Absolute paths of `.md` files.
 */
function collectMarkdown(dir) {
  const files = [];
  for (const entry of readdirSync(dir)) {
    if (SKIP_DIRS.has(entry)) continue;
    const full = join(dir, entry);
    if (statSync(full).isDirectory()) files.push(...collectMarkdown(full));
    else if (entry.toLowerCase().endsWith(".md")) files.push(full);
  }
  return files;
}

/**
 * Converts a Markdown heading into the anchor slug GitHub generates for it.
 * GitHub lowercases, drops punctuation except hyphens/underscores, and turns spaces
 * into hyphens without collapsing repeats.
 * @param heading - Raw heading text without the leading hashes.
 * @returns The anchor slug.
 */
function slugify(heading) {
  return heading
    .trim()
    .toLowerCase()
    .replace(/`/g, "")
    .replace(/\[([^\]]*)\]\([^)]*\)/g, "$1")
    .replace(/[^\p{L}\p{N}\s_-]/gu, "")
    .replace(/\s/g, "-");
}

/**
 * Extracts the set of anchors a Markdown file exposes, de-duplicated the way GitHub does.
 * @param text - File contents.
 * @returns Set of anchor slugs.
 */
function anchorsOf(text) {
  const anchors = new Set();
  const seen = new Map();
  let inFence = false;
  for (const line of text.split(/\r?\n/)) {
    if (/^\s*(```|~~~)/.test(line)) inFence = !inFence;
    if (inFence) continue;
    const match = /^#{1,6}\s+(.*)$/.exec(line);
    if (!match) continue;
    const base = slugify(match[1]);
    const count = seen.get(base) ?? 0;
    anchors.add(count === 0 ? base : `${base}-${count}`);
    seen.set(base, count + 1);
  }
  return anchors;
}

/**
 * Finds inline Markdown links outside fenced code blocks.
 * @param text - File contents.
 * @returns Link targets with their 1-based line numbers.
 */
function linksOf(text) {
  const links = [];
  let inFence = false;
  text.split(/\r?\n/).forEach((line, index) => {
    if (/^\s*(```|~~~)/.test(line)) inFence = !inFence;
    if (inFence) return;
    const stripped = line.replace(/`[^`]*`/g, "");
    for (const match of stripped.matchAll(/\[[^\]]*\]\(([^)\s]+)(?:\s+"[^"]*")?\)/g)) {
      links.push({ target: match[1], line: index + 1 });
    }
  });
  return links;
}

const files = collectMarkdown(ROOT);
const anchorCache = new Map();
const errors = [];

for (const file of files) {
  const text = readFileSync(file, "utf8");
  for (const { target, line } of linksOf(text)) {
    if (/^(https?:|mailto:)/i.test(target)) continue;
    const [pathPart, anchor] = target.split("#");
    const targetFile = pathPart ? resolve(dirname(file), decodeURI(pathPart)) : file;
    const where = `${relative(ROOT, file)}:${line}`;
    if (!existsSync(targetFile)) {
      errors.push(`${where} → missing file: ${target}`);
      continue;
    }
    if (anchor && targetFile.toLowerCase().endsWith(".md")) {
      if (!anchorCache.has(targetFile)) {
        anchorCache.set(targetFile, anchorsOf(readFileSync(targetFile, "utf8")));
      }
      if (!anchorCache.get(targetFile).has(anchor)) {
        errors.push(`${where} → missing anchor: ${target}`);
      }
    }
  }
}

if (errors.length > 0) {
  console.error(`Documentation link check failed (${errors.length} problem(s)):`);
  for (const error of errors) console.error(`  - ${error}`);
  process.exit(1);
}
console.log(`Documentation link check passed: ${files.length} Markdown files.`);

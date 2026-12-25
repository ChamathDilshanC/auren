#!/usr/bin/env node
/**
 * @file create-admin-user.mjs
 * @description Creates (or promotes) a Supabase Auth user with `app_metadata.role = "admin"`
 * so they can use the AUREN admin panel. Works against the local stack or a hosted project.
 * Usage:
 *   SUPABASE_URL=http://127.0.0.1:55421 SUPABASE_SERVICE_ROLE_KEY=... \
 *   ADMIN_EMAIL=admin@example.com ADMIN_PASSWORD='a long password' \
 *   node scripts/create-admin-user.mjs
 * @author ChamathDilshanC
 * @created 2026-12-24
 * @lastModified 2026-12-24
 * @module scripts/create-admin-user
 */

const MIN_PASSWORD_LENGTH = 12;

const { SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, ADMIN_EMAIL, ADMIN_PASSWORD } = process.env;

/**
 * Stops the script with a message and a non-zero exit code.
 * @param message - Explanation printed to stderr.
 */
function fail(message) {
  console.error(`create-admin-user: ${message}`);
  process.exit(1);
}

if (!SUPABASE_URL || !SUPABASE_SERVICE_ROLE_KEY) fail("SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY are required");
if (!ADMIN_EMAIL) fail("ADMIN_EMAIL is required");

const baseUrl = SUPABASE_URL.replace(/\/$/, "");
const headers = { apikey: SUPABASE_SERVICE_ROLE_KEY, "Content-Type": "application/json" };
// Legacy service-role keys are JWTs and also go in Authorization; opaque sb_secret_ keys do not.
if (SUPABASE_SERVICE_ROLE_KEY.startsWith("eyJ")) headers.Authorization = `Bearer ${SUPABASE_SERVICE_ROLE_KEY}`;

/**
 * Calls the Supabase Auth admin API.
 * @param path - Path below `/auth/v1/admin`.
 * @param init - fetch options.
 * @returns Parsed JSON body.
 * @throws {Error} When the API answers with a non-2xx status.
 */
async function adminApi(path, init = {}) {
  const response = await fetch(`${baseUrl}/auth/v1/admin${path}`, { ...init, headers });
  const body = await response.json().catch(() => ({}));
  if (!response.ok) throw new Error(`${init.method ?? "GET"} ${path} → ${response.status} ${body.msg ?? body.message ?? ""}`);
  return body;
}

/**
 * Finds an existing user by email (scans pages of the admin user list).
 * @param email - Email to look for (case-insensitive).
 * @returns The user object, or undefined.
 */
async function findUser(email) {
  for (let page = 1; page <= 50; page += 1) {
    const { users = [] } = await adminApi(`/users?page=${page}&per_page=100`);
    const match = users.find((user) => user.email?.toLowerCase() === email.toLowerCase());
    if (match || users.length < 100) return match;
  }
  return undefined;
}

const existing = await findUser(ADMIN_EMAIL);
if (existing) {
  await adminApi(`/users/${existing.id}`, {
    method: "PUT",
    body: JSON.stringify({ app_metadata: { ...existing.app_metadata, role: "admin" } }),
  });
  console.log(`Promoted existing user ${ADMIN_EMAIL} to admin. They must sign in again to refresh their token.`);
} else {
  if (!ADMIN_PASSWORD || ADMIN_PASSWORD.length < MIN_PASSWORD_LENGTH) {
    fail(`ADMIN_PASSWORD with at least ${MIN_PASSWORD_LENGTH} characters is required for a new user`);
  }
  await adminApi("/users", {
    method: "POST",
    body: JSON.stringify({
      email: ADMIN_EMAIL,
      password: ADMIN_PASSWORD,
      email_confirm: true,
      app_metadata: { role: "admin" },
    }),
  });
  console.log(`Created admin user ${ADMIN_EMAIL}.`);
}

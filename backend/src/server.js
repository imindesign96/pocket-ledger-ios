import { createHash, randomUUID } from "node:crypto";
import http from "node:http";
import path from "node:path";
import { fileURLToPath } from "node:url";

const accessToken = "demo-access-token";
const refreshToken = "demo-refresh-token";
const validCategories = new Set([
  "food",
  "transport",
  "shopping",
  "utilities",
  "health",
  "other",
]);

function seedExpenses() {
  const now = new Date();
  return new Map([
    [
      "11111111-1111-1111-1111-111111111111",
      {
        id: "11111111-1111-1111-1111-111111111111",
        merchant_name: "Backend Grocery",
        amount_minor: 3280,
        currency_code: "JPY",
        category: "food",
        purchased_at: now.toISOString(),
        note: "Synced seed",
        version: 1,
        updated_at: now.toISOString(),
        deleted_at: null,
      },
    ],
  ]);
}

function sendJSON(response, statusCode, body, headers = {}) {
  response.writeHead(statusCode, {
    "content-type": "application/json; charset=utf-8",
    "cache-control": "no-store",
    ...headers,
  });
  response.end(JSON.stringify(body));
}

async function readJSON(request) {
  const chunks = [];
  let size = 0;
  for await (const chunk of request) {
    size += chunk.length;
    if (size > 256 * 1024) throw new Error("request_too_large");
    chunks.push(chunk);
  }
  return JSON.parse(Buffer.concat(chunks).toString("utf8"));
}

function isAuthenticated(request) {
  return request.headers.authorization === `Bearer ${accessToken}`;
}

function fingerprint(value) {
  return createHash("sha256").update(JSON.stringify(value)).digest("hex");
}

function isExpensePayload(value) {
  return (
    value &&
    typeof value.id === "string" &&
    typeof value.merchant_name === "string" &&
    value.merchant_name.trim().length > 0 &&
    Number.isSafeInteger(value.amount_minor) &&
    value.amount_minor > 0 &&
    typeof value.currency_code === "string" &&
    validCategories.has(value.category) &&
    !Number.isNaN(Date.parse(value.purchased_at))
  );
}

function canonicalExpense(payload, version) {
  const now = new Date().toISOString();
  return {
    id: payload.id,
    merchant_name: payload.merchant_name.trim(),
    amount_minor: payload.amount_minor,
    currency_code: payload.currency_code,
    category: payload.category,
    purchased_at: payload.purchased_at,
    note: typeof payload.note === "string" ? payload.note : "",
    version,
    updated_at: now,
    deleted_at: null,
  };
}

export function createPocketLedgerServer() {
  const expenses = seedExpenses();
  const idempotencyRecords = new Map();

  return http.createServer(async (request, response) => {
    const requestURL = new URL(request.url, `http://${request.headers.host ?? "localhost"}`);

    if (request.method === "GET" && requestURL.pathname === "/health") {
      return sendJSON(response, 200, { status: "ok" });
    }

    if (request.method === "POST" && requestURL.pathname === "/v1/auth/refresh") {
      let body;
      try {
        body = await readJSON(request);
      } catch {
        return sendJSON(response, 400, { error: "invalid_json" });
      }
      if (body.refresh_token !== refreshToken) {
        return sendJSON(response, 401, { error: "invalid_refresh_token" });
      }
      return sendJSON(response, 200, {
        access_token: accessToken,
        refresh_token: refreshToken,
        expires_in: 3600,
      });
    }

    if (requestURL.pathname.startsWith("/v1/") && !isAuthenticated(request)) {
      return sendJSON(response, 401, { error: "unauthorized" });
    }

    if (request.method === "GET" && requestURL.pathname === "/v1/expenses") {
      const limit = Math.min(50, Math.max(1, Number(requestURL.searchParams.get("limit") ?? 20)));
      const cursor = Math.max(0, Number(requestURL.searchParams.get("cursor") ?? 0));
      const visible = [...expenses.values()]
        .filter((expense) => expense.deleted_at === null)
        .sort((left, right) => left.updated_at.localeCompare(right.updated_at));
      const items = visible.slice(cursor, cursor + limit);
      const nextCursor = cursor + limit < visible.length ? String(cursor + limit) : null;
      return sendJSON(response, 200, { items, next_cursor: nextCursor });
    }

    if (request.method === "POST" && requestURL.pathname === "/v1/sync") {
      const idempotencyKey = request.headers["idempotency-key"];
      if (typeof idempotencyKey !== "string" || !/^[A-Za-z0-9._-]{8,128}$/.test(idempotencyKey)) {
        return sendJSON(response, 400, { error: "invalid_idempotency_key" });
      }

      let body;
      try {
        body = await readJSON(request);
      } catch {
        return sendJSON(response, 400, { error: "invalid_json" });
      }
      if (!Array.isArray(body.mutations) || body.mutations.length > 100) {
        return sendJSON(response, 422, { error: "invalid_mutations" });
      }

      const requestFingerprint = fingerprint(body);
      const replay = idempotencyRecords.get(idempotencyKey);
      if (replay && replay.fingerprint !== requestFingerprint) {
        return sendJSON(response, 409, { error: "idempotency_conflict" });
      }
      if (replay) {
        return sendJSON(response, 200, replay.result, { "idempotency-replayed": "true" });
      }

      const accepted = [];
      const conflicts = [];
      for (const mutation of body.mutations) {
        const existing = expenses.get(mutation.expense_id);
        const currentVersion = existing?.version ?? 0;

        if (mutation.base_version !== currentVersion) {
          conflicts.push({
            mutation_id: mutation.mutation_id,
            local: mutation.payload ?? null,
            server: existing ?? null,
          });
          continue;
        }

        if (mutation.kind === "delete") {
          if (!existing) {
            accepted.push({ mutation_id: mutation.mutation_id, expense: null });
            continue;
          }
          const deleted = {
            ...existing,
            version: existing.version + 1,
            updated_at: new Date().toISOString(),
            deleted_at: new Date().toISOString(),
          };
          expenses.set(existing.id, deleted);
          accepted.push({ mutation_id: mutation.mutation_id, expense: deleted });
          continue;
        }

        if (mutation.kind !== "upsert" || !isExpensePayload(mutation.payload)) {
          return sendJSON(response, 422, { error: "invalid_mutation_payload" });
        }

        const saved = canonicalExpense(mutation.payload, currentVersion + 1);
        expenses.set(saved.id, saved);
        accepted.push({ mutation_id: mutation.mutation_id, expense: saved });
      }

      const result = { accepted, conflicts, server_time: new Date().toISOString() };
      idempotencyRecords.set(idempotencyKey, {
        fingerprint: requestFingerprint,
        result,
      });
      return sendJSON(response, 200, result);
    }

    return sendJSON(response, 404, { error: "not_found", request_id: randomUUID() });
  });
}

const isMainModule = process.argv[1]
  && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url);
if (isMainModule) {
  const port = Number(process.env.PORT ?? 8090);
  createPocketLedgerServer().listen(port, "127.0.0.1", () => {
    console.log(`PocketLedger API listening on http://127.0.0.1:${port}`);
  });
}


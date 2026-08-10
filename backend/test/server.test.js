import assert from "node:assert/strict";
import { after, before, test } from "node:test";
import { randomUUID } from "node:crypto";
import { createPocketLedgerServer } from "../src/server.js";

let server;
let baseURL;

before(async () => {
  server = createPocketLedgerServer();
  await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));
  baseURL = `http://127.0.0.1:${server.address().port}`;
});

after(async () => {
  await new Promise((resolve, reject) =>
    server.close((error) => (error ? reject(error) : resolve()))
  );
});

test("protected endpoints reject missing access token", async () => {
  const response = await fetch(`${baseURL}/v1/expenses`);
  assert.equal(response.status, 401);
});

test("refresh endpoint returns a new access session", async () => {
  const response = await fetch(`${baseURL}/v1/auth/refresh`, {
    method: "POST",
    headers: { "content-type": "application/json" },
    body: JSON.stringify({ refresh_token: "demo-refresh-token" }),
  });
  const body = await response.json();
  assert.equal(response.status, 200);
  assert.equal(body.access_token, "demo-access-token");
});

test("expense endpoint uses cursor pagination", async () => {
  const response = await fetch(`${baseURL}/v1/expenses?limit=1`, {
    headers: { authorization: "Bearer demo-access-token" },
  });
  const body = await response.json();
  assert.equal(response.status, 200);
  assert.equal(body.items.length, 1);
  assert.equal(body.next_cursor, null);
});

test("sync creates an expense and safely replays the request", async () => {
  const expenseID = randomUUID();
  const mutationID = randomUUID();
  const purchasedAt = new Date().toISOString();
  const request = () => fetch(`${baseURL}/v1/sync`, {
    method: "POST",
    headers: {
      authorization: "Bearer demo-access-token",
      "content-type": "application/json",
      "idempotency-key": `sync-${mutationID}`,
    },
    body: JSON.stringify({
      mutations: [{
        mutation_id: mutationID,
        expense_id: expenseID,
        kind: "upsert",
        base_version: 0,
        payload: {
          id: expenseID,
          merchant_name: "Offline Cafe",
          amount_minor: 780,
          currency_code: "JPY",
          category: "food",
          purchased_at: purchasedAt,
          note: "",
        },
      }],
    }),
  });

  const first = await request();
  const second = await request();
  const firstBody = await first.json();
  const secondBody = await second.json();

  assert.equal(first.status, 200);
  assert.equal(firstBody.accepted[0].expense.version, 1);
  assert.equal(second.headers.get("idempotency-replayed"), "true");
  assert.deepEqual(secondBody, firstBody);
});

test("stale base version returns an explicit conflict", async () => {
  const mutationID = randomUUID();
  const response = await fetch(`${baseURL}/v1/sync`, {
    method: "POST",
    headers: {
      authorization: "Bearer demo-access-token",
      "content-type": "application/json",
      "idempotency-key": `sync-${mutationID}`,
    },
    body: JSON.stringify({
      mutations: [{
        mutation_id: mutationID,
        expense_id: "11111111-1111-1111-1111-111111111111",
        kind: "upsert",
        base_version: 0,
        payload: {
          id: "11111111-1111-1111-1111-111111111111",
          merchant_name: "Stale edit",
          amount_minor: 100,
          currency_code: "JPY",
          category: "other",
          purchased_at: new Date().toISOString(),
          note: "",
        },
      }],
    }),
  });
  const body = await response.json();

  assert.equal(response.status, 200);
  assert.equal(body.accepted.length, 0);
  assert.equal(body.conflicts.length, 1);
  assert.equal(body.conflicts[0].server.version, 1);
});

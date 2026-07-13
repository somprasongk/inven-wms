// GET /api/state  — returns all WMS data from Cloudflare D1.
// Bound D1 database is available as env.DB (binding name "DB").

const JSON_HEADERS = { 'Content-Type': 'application/json; charset=utf-8' };

async function nextNum(db, type, base) {
  // ref looks like "GR-1044" / "GI-2086"; take the numeric part after the dash.
  const row = await db
    .prepare("SELECT MAX(CAST(substr(ref, 4) AS INTEGER)) AS m FROM movements WHERE type = ?")
    .bind(type)
    .first();
  return row && row.m != null ? row.m + 1 : base;
}

export async function onRequestGet({ env }) {
  const db = env.DB;
  if (!db) {
    return new Response(JSON.stringify({ error: 'D1 binding "DB" is not configured' }), { status: 500, headers: JSON_HEADERS });
  }
  try {
    const [items, locations, movements] = await Promise.all([
      db.prepare('SELECT id, name, en, cat, unit, cost, reorder, condition FROM items ORDER BY id').all(),
      db.prepare('SELECT id, name, zone, cap FROM locations ORDER BY id').all(),
      db.prepare(
        'SELECT id, ref, type, item_id AS itemId, loc_id AS locId, qty, staff, note, date ' +
        'FROM movements ORDER BY date DESC, id DESC'
      ).all(),
    ]);
    const nextRef = {
      receipt: await nextNum(db, 'receipt', 1044),
      issue: await nextNum(db, 'issue', 2086),
    };
    const body = {
      items: items.results,
      locations: locations.results,
      movements: movements.results,
      nextRef,
    };
    return new Response(JSON.stringify(body), { headers: JSON_HEADERS });
  } catch (e) {
    return new Response(JSON.stringify({ error: String(e && e.message || e) }), { status: 500, headers: JSON_HEADERS });
  }
}

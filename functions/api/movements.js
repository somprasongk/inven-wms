// POST /api/movements  — record a receipt or issue in Cloudflare D1.
// Body: { type: 'receipt' | 'issue', itemId, locId, qty, note?, staff? }
// The server assigns the document ref (GR-####/GI-####) and the date,
// and rejects an issue that exceeds the on-hand balance in that location.

const JSON_HEADERS = { 'Content-Type': 'application/json; charset=utf-8' };

const json = (obj, status = 200) =>
  new Response(JSON.stringify(obj), { status, headers: JSON_HEADERS });
const err = (message, status = 400) => json({ error: message }, status);

async function nextNum(db, type, base) {
  const row = await db
    .prepare("SELECT MAX(CAST(substr(ref, 4) AS INTEGER)) AS m FROM movements WHERE type = ?")
    .bind(type)
    .first();
  return row && row.m != null ? row.m + 1 : base;
}

export async function onRequestPost({ request, env }) {
  const db = env.DB;
  if (!db) return err('D1 binding "DB" is not configured', 500);

  let b;
  try { b = await request.json(); } catch { return err('invalid JSON body'); }

  const type = b.type;
  const itemId = b.itemId;
  const locId = b.locId;
  const qty = Math.round(Number(b.qty));
  const note = (b.note != null && String(b.note).trim()) ? String(b.note).trim() : '-';
  const staff = (b.staff && String(b.staff).trim()) || 'สมชาย ทองดี';

  if (type !== 'receipt' && type !== 'issue') return err('type must be "receipt" or "issue"');
  if (!itemId || !locId || !(qty > 0)) return err('itemId, locId and qty (> 0) are required');

  try {
    const item = await db.prepare('SELECT id, unit FROM items WHERE id = ?').bind(itemId).first();
    if (!item) return err('unknown item: ' + itemId);
    const loc = await db.prepare('SELECT id FROM locations WHERE id = ?').bind(locId).first();
    if (!loc) return err('unknown location: ' + locId);

    if (type === 'issue') {
      const bal = await db
        .prepare("SELECT COALESCE(SUM(CASE WHEN type='receipt' THEN qty ELSE -qty END), 0) AS b " +
                 "FROM movements WHERE item_id = ? AND loc_id = ?")
        .bind(itemId, locId)
        .first();
      const onHand = (bal && bal.b) || 0;
      if (qty > onHand) return err('จำนวนเกินคงเหลือใน Location นี้ (คงเหลือ ' + onHand + ')', 409);
    }

    const base = type === 'receipt' ? 1044 : 2086;
    const ref = (type === 'receipt' ? 'GR-' : 'GI-') + (await nextNum(db, type, base));
    const date = new Date().toISOString().slice(0, 10);

    const res = await db
      .prepare('INSERT INTO movements (ref, type, item_id, loc_id, qty, staff, note, date) VALUES (?,?,?,?,?,?,?,?)')
      .bind(ref, type, itemId, locId, qty, staff, note, date)
      .run();

    const movement = {
      id: res.meta && res.meta.last_row_id,
      ref, type, itemId, locId, qty, staff, note, date,
    };
    return json({ movement }, 201);
  } catch (e) {
    return err(String(e && e.message || e), 500);
  }
}

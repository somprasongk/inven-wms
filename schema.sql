-- Cloudflare D1 schema + seed for คลังสินค้า WMS
-- Run once in the D1 Console (Cloudflare dashboard -> D1 -> your DB -> Console),
-- or:  npx wrangler d1 execute inven-wms --remote --file=./schema.sql
-- Safe to re-run: tables use IF NOT EXISTS and seeds use INSERT OR IGNORE.

CREATE TABLE IF NOT EXISTS items (
  id        TEXT PRIMARY KEY,
  name      TEXT NOT NULL,
  en        TEXT,
  cat       TEXT,
  unit      TEXT,
  cost      REAL,
  reorder   INTEGER,
  condition TEXT NOT NULL DEFAULT 'new'   -- 'new' | 'used'
);

CREATE TABLE IF NOT EXISTS locations (
  id   TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  zone TEXT,
  cap  INTEGER
);

CREATE TABLE IF NOT EXISTS movements (
  id      INTEGER PRIMARY KEY AUTOINCREMENT,
  ref     TEXT NOT NULL,
  type    TEXT NOT NULL CHECK (type IN ('receipt','issue')),
  item_id TEXT NOT NULL REFERENCES items(id),
  loc_id  TEXT NOT NULL REFERENCES locations(id),
  qty     INTEGER NOT NULL,
  staff   TEXT,
  note    TEXT,
  date    TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_mv_item ON movements(item_id);
CREATE INDEX IF NOT EXISTS idx_mv_loc  ON movements(loc_id);
CREATE INDEX IF NOT EXISTS idx_mv_type ON movements(type);

-- ---- items ----
INSERT OR IGNORE INTO items (id, name, en, cat, unit, cost, reorder, condition) VALUES
  ('SKU-1001','สายชาร์จ USB-C','USB-C Cable 1.5m','อุปกรณ์เสริม','ชิ้น',45,100,'new'),
  ('SKU-1002','หูฟังบลูทูธ','Bluetooth Headphone','อุปกรณ์เสริม','ชิ้น',320,40,'new'),
  ('SKU-1003','พาวเวอร์แบงค์ 10000mAh','Power Bank 10000mAh','อุปกรณ์เสริม','ชิ้น',280,50,'new'),
  ('SKU-2001','เมาส์ไร้สาย','Wireless Mouse','อุปกรณ์คอม','ชิ้น',190,60,'used'),
  ('SKU-2002','คีย์บอร์ดเกมมิ่ง','Gaming Keyboard','อุปกรณ์คอม','ชิ้น',450,30,'new'),
  ('SKU-2003','เว็บแคม HD','Webcam 1080p','อุปกรณ์คอม','ชิ้น',690,25,'used'),
  ('SKU-3001','ฟิล์มกันรอย','Screen Protector','อุปกรณ์เสริม','ชิ้น',25,200,'new'),
  ('SKU-3002','เคสมือถือ','Phone Case','อุปกรณ์เสริม','ชิ้น',60,150,'new'),
  ('SKU-4001','อะแดปเตอร์ 65W','GaN Adapter 65W','อุปกรณ์เสริม','ชิ้น',250,40,'new'),
  ('SKU-4002','USB Hub 7 พอร์ต','USB Hub 7-port','อุปกรณ์คอม','ชิ้น',350,35,'used');

-- ---- locations ----
INSERT OR IGNORE INTO locations (id, name, zone, cap) VALUES
  ('A-01','แร็ค A ชั้น 1','โซน A',1200),
  ('A-02','แร็ค A ชั้น 2','โซน A',1200),
  ('B-01','แร็ค B ชั้น 1','โซน B',900),
  ('B-02','แร็ค B ชั้น 2','โซน B',900),
  ('C-01','พื้นที่หยิบสินค้า','โซน C',1000),
  ('RET','พื้นที่รับคืน / QC','รับคืน',400);

-- ---- movements (seed history) ----
INSERT OR IGNORE INTO movements (id, ref, type, item_id, loc_id, qty, staff, note, date) VALUES
  (1,'GR-1043','receipt','SKU-2001','C-01',80,'วิชัย','เติมพื้นที่หยิบ','2026-06-30'),
  (2,'GR-1042','receipt','SKU-1001','A-02',150,'สมชาย','โอนเข้าโซน A2','2026-06-30'),
  (3,'GI-2085','issue','SKU-1001','A-01',180,'ปนัดดา','SO-5521','2026-06-29'),
  (4,'GR-1041','receipt','SKU-1001','A-01',600,'สมชาย','PO-7781','2026-06-29'),
  (5,'GI-2084','issue','SKU-2001','B-01',60,'ปนัดดา','SO-5520','2026-06-29'),
  (6,'GR-1040','receipt','SKU-1002','A-02',260,'สมชาย','PO-7780','2026-06-29'),
  (7,'GI-2083','issue','SKU-3001','C-01',650,'ปนัดดา','SO-5519','2026-06-28'),
  (8,'GR-1039','receipt','SKU-2002','B-01',140,'อรอุมา','PO-7779','2026-06-28'),
  (9,'GI-2082','issue','SKU-1002','A-02',95,'ปนัดดา','SO-5518','2026-06-28'),
  (10,'GR-1038','receipt','SKU-2001','B-01',200,'อรอุมา','PO-7778','2026-06-28'),
  (11,'GI-2081','issue','SKU-2002','B-01',72,'ธนา','SO-5517','2026-06-27'),
  (12,'GR-1037','receipt','SKU-1003','A-02',320,'สมชาย','PO-7776','2026-06-27'),
  (13,'GI-2080','issue','SKU-3002','C-01',380,'ธนา','SO-5516','2026-06-27'),
  (14,'GR-1036','receipt','SKU-3001','C-01',1100,'วิชัย','PO-7775','2026-06-27'),
  (15,'GI-2079','issue','SKU-2003','B-02',50,'ธนา','SO-5515','2026-06-26'),
  (16,'GR-1035','receipt','SKU-3002','C-01',620,'วิชัย','PO-7774','2026-06-26'),
  (17,'GI-2078','issue','SKU-1003','A-02',110,'ปนัดดา','SO-5514','2026-06-26'),
  (18,'GR-1034','receipt','SKU-2003','B-02',60,'อรอุมา','PO-7772','2026-06-26'),
  (19,'GI-2077','issue','SKU-4002','B-02',68,'ธนา','SO-5513','2026-06-25'),
  (20,'GR-1033','receipt','SKU-4001','A-01',130,'สมชาย','PO-7771','2026-06-25'),
  (21,'GR-1032','receipt','SKU-4002','B-02',95,'อรอุมา','PO-7770','2026-06-25'),
  (22,'GI-2076','issue','SKU-4001','A-01',95,'ปนัดดา','SO-5512','2026-06-24');

# นำแอป WMS ขึ้น Cloudflare (เก็บข้อมูลด้วย D1 + โฮสต์ฟรีบน Pages)

แอปนี้เก็บข้อมูล (สินค้า / Location / การเคลื่อนไหว) ไว้ใน **Cloudflare D1** (ฐานข้อมูล SQL)
และโฮสต์หน้าเว็บ + API บน **Cloudflare Pages** — ฟรีทั้งหมด

> ถ้าเปิดแอปแล้วต่อ D1 ไม่ได้ (เช่น เปิดไฟล์ตรงๆ หรือดูใน Claude Design) แอปจะใช้ข้อมูลตัวอย่างในเครื่องแทนโดยอัตโนมัติ ไม่พัง

---

## โครงไฟล์

```
public/            ← หน้าเว็บที่ deploy (Cloudflare Pages เสิร์ฟโฟลเดอร์นี้)
  index.html         แอป WMS (ต่อ /api ของ D1; มี fallback ในตัว)
  support.js         runtime
functions/         ← API (Cloudflare Pages Functions) ต่อ D1
  api/state.js       GET  /api/state       → ดึงข้อมูลทั้งหมด
  api/movements.js   POST /api/movements   → บันทึกรับเข้า/จ่ายออก
schema.sql         ← สร้างตาราง + ใส่ข้อมูลตั้งต้น (รันครั้งเดียวใน D1)
wrangler.toml      ← config (จำเป็นเฉพาะถ้าใช้ Wrangler CLI)
```

## สิ่งที่ต้องมี (ฟรีทั้งคู่)
- บัญชี **GitHub** — https://github.com/signup
- บัญชี **Cloudflare** — https://dash.cloudflare.com/sign-up

---

## ขั้นที่ 1 — เอาโค้ดขึ้น GitHub

**วิธี A (ง่ายสุด ไม่ต้องลงโปรแกรม): อัปโหลดผ่านเว็บ**
1. ไปที่ https://github.com/new → ตั้งชื่อ repo เช่น `inven-wms` → กด **Create repository**
2. ในหน้า repo กด **uploading an existing file**
3. ลากไฟล์/โฟลเดอร์ทั้งหมดใน`D:\Inven` (ยกเว้นโฟลเดอร์ `.claude`) มาวาง แล้วกด **Commit changes**

**วิธี B (ถ้ามี Git): ผ่าน command line**
```bash
cd D:\Inven
git init
git add .
git commit -m "WMS: Cloudflare D1 + Pages"
git branch -M main
git remote add origin https://github.com/<ชื่อคุณ>/inven-wms.git
git push -u origin main
```
> `.gitignore` กันไฟล์ในเครื่อง (`.claude/`, `node_modules` ฯลฯ) ให้แล้ว

---

## ขั้นที่ 2 — สร้างฐานข้อมูล D1

1. Cloudflare dashboard → เมนูซ้าย **Storage & Databases → D1 SQL Database** → **Create**
2. ตั้งชื่อ **`inven-wms`** → **Create**

## ขั้นที่ 3 — ใส่ตาราง + ข้อมูลตั้งต้น

1. เปิดฐานข้อมูล `inven-wms` ที่เพิ่งสร้าง → แท็บ **Console**
2. เปิดไฟล์ `schema.sql` คัดลอกทั้งหมด → วางในช่อง Console → **Execute**
   (รันซ้ำได้ ไม่ทำข้อมูลซ้ำ) จะได้ 10 สินค้า, 6 Location, 22 รายการเคลื่อนไหว

---

## ขั้นที่ 4 — สร้างโปรเจกต์ Pages ต่อกับ GitHub

1. Cloudflare dashboard → **Workers & Pages → Create → Pages → Connect to Git**
2. เลือก repo `inven-wms` → **Begin setup**
3. ตั้งค่า build:
   - **Framework preset:** `None`
   - **Build command:** *(เว้นว่าง)*
   - **Build output directory:** `public`
4. กด **Save and Deploy** → รอสักครู่ได้ URL เช่น `https://inven-wms.pages.dev`

> ตอนนี้หน้าเว็บขึ้นแล้ว แต่ยัง "ต่อ D1 ไม่ได้" (แอปจะโชว์ข้อมูลตัวอย่าง) ทำขั้นที่ 5 ต่อ

## ขั้นที่ 5 — ผูก D1 เข้ากับ Pages  ⭐ สำคัญ

1. เข้าโปรเจกต์ Pages → **Settings → Functions → D1 database bindings** → **Add binding**
   - **Variable name:** `DB`  ← ต้องเป๊ะตามนี้ (โค้ดอ่าน `env.DB`)
   - **D1 database:** `inven-wms`
2. **Save**
3. ไปแท็บ **Deployments** → ที่ deploy ล่าสุดกด **⋯ → Retry deployment** (เพื่อให้ binding มีผล)

## ขั้นที่ 6 — เสร็จ ✅
เปิด URL `https://inven-wms.pages.dev` — ข้อมูลจะมาจาก D1 แล้ว
ลองกด **รับเข้า/จ่ายออก** บันทึก แล้วรีเฟรช ข้อมูลยังอยู่ (ถูกเก็บใน D1)

---

## อัปเดตแอปภายหลัง
แก้ไฟล์ในเครื่อง → push ขึ้น GitHub อีกครั้ง → Cloudflare Pages จะ deploy ใหม่ให้อัตโนมัติ

## เพิ่ม/แก้รายการสินค้า
ตอนนี้ยังไม่มีหน้าจอเพิ่มสินค้า (แอปโฟกัสรับเข้า/จ่ายออก) เพิ่มสินค้าใหม่ได้ที่ **D1 → Console**:
```sql
INSERT INTO items (id, name, en, cat, unit, cost, reorder, condition)
VALUES ('SKU-5001','ชื่อสินค้า','English name','อุปกรณ์คอม','ชิ้น',100,30,'new');
```
(อยากได้หน้าจอจัดการสินค้าในแอปเลย บอกได้ เดี๋ยวเพิ่ม CRUD ให้)

## โควตาฟรี (พอเหลือเฟือสำหรับงานคลังทั่วไป)
- **D1:** 5 GB, อ่าน 5 ล้าน/วัน, เขียน 100,000 แถว/วัน
- **Pages:** เว็บ static ไม่จำกัด, Functions 100,000 request/วัน

## ทางเลือก: deploy ด้วย Wrangler CLI (ต้องลง Node.js ก่อน)
```bash
npm i -g wrangler
wrangler login
wrangler d1 create inven-wms          # เอา database_id ไปใส่ใน wrangler.toml
wrangler d1 execute inven-wms --remote --file=./schema.sql
wrangler pages deploy public          # หรือผูกกับ Git ตามด้านบน
```

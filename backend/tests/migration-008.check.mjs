import { PGlite } from "@electric-sql/pglite";
import fs from "node:fs";

const db = new PGlite();
await db.exec(`
CREATE TABLE sources (
  id SERIAL PRIMARY KEY, name TEXT NOT NULL, url TEXT NOT NULL, rss_url TEXT NOT NULL,
  logo_url TEXT, country TEXT NOT NULL CHECK (country IN ('XK','AL','MK','RS','ME','CH')),
  is_active BOOLEAN DEFAULT true, last_fetched_at TIMESTAMPTZ, last_fetch_status TEXT,
  created_at TIMESTAMPTZ DEFAULT now());
INSERT INTO sources (name,url,rss_url,country,is_active) VALUES
  ('Zëri','https://zeri.info','https://zeri.info/rss','XK',false),
  ('Insajderi','https://insajderi.org','https://insajderi.org/feed/','XK',false),
  ('Telegrafi','https://telegrafi.com','https://telegrafi.com/feed/','XK',true);
`);

const sql = fs.readFileSync(
  "/Users/fatmirmaloku/Claude Code/Lajme/backend/supabase/migrations/008_add_12_verified_sources.sql",
  "utf8"
);
await db.exec(sql);
await db.exec(sql); // second run proves idempotency

const total = (await db.query("SELECT count(*)::int c FROM sources")).rows[0].c;
const active = (await db.query("SELECT count(*)::int c FROM sources WHERE is_active")).rows[0].c;
const dups = (await db.query("SELECT url FROM sources GROUP BY url HAVING count(*) > 1")).rows;
const zeri = (await db.query("SELECT rss_url, is_active FROM sources WHERE url = $1", ["https://zeri.info"])).rows[0];
const ins = (await db.query("SELECT is_active FROM sources WHERE url = $1", ["https://insajderi.org"])).rows[0];

console.log({ total, active, duplicates: dups.length, zeri, insajderi: ins });
const ok = total === 13 && active === 13 && dups.length === 0 &&
  zeri.rss_url === "https://zeri.info/feed/" && zeri.is_active && ins.is_active;
console.log(ok ? "PGLITE_MIGRATION_PASS" : "PGLITE_MIGRATION_FAIL");
process.exit(ok ? 0 : 1);

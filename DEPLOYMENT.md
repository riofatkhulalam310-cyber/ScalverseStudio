# Panduan Deploy ScaleVerse Studio (Gratis 24 Jam Tanpa Kartu Visa)

## 1. Arsitektur Live Sekarang (100% Cloudflare — Online 24 Jam)
- **Website & API Endpoint:** `https://scaleverse-studio.scaleverse-studio.workers.dev`
- **Frontend (Flutter Web Static Assets):** Disajikan langsung dari Cloudflare Workers Static Assets (`mobile/build/web`) dengan SPA routing (`not_found_handling: single-page-application`).
- **Backend API (`/api/v1/*`):** Berjalan di Cloudflare Worker (`cloudflare-worker/src/worker.js`) dengan autentikasi PBKDF2-SHA256 + Bearer token, keranjang belanja, checkout QRIS, multi-admin approval queue, katalog produk, paket diorama, dan rental miniatur.
- **Database Cloud Permanen (Gratis):** **Cloudflare D1** (`scaleverse-studio-db`) memakai skema di `cloudflare-worker/schema.sql` dan seed awal di `cloudflare-worker/seed_catalog.sql`.
- **Tidak butuh laptop menyala & tidak butuh kartu Visa.**

---

## 2. Struktur File Cloudflare Worker + D1
- `cloudflare-worker/src/worker.js` — Router API `/api/v1/*` + fallback `env.ASSETS.fetch(request)`.
- `cloudflare-worker/schema.sql` — Skema tabel D1 (SQLite serverless).
- `cloudflare-worker/seed_catalog.sql` — Data awal kategori, produk, paket diorama, item rental, dan role.

---

## 3. Cara Rebuild & Update Frontend Flutter Web
```powershell
cd mobile
flutter build web --release --dart-define=API_BASE_URL=https://scaleverse-studio.scaleverse-studio.workers.dev/api/v1
```
Lalu unggah ulang aset `mobile/build/web` dan `cloudflare-worker/src/worker.js` ke Cloudflare Worker `scaleverse-studio` (binding D1 `DB`).

---

## 4. Alternatif Backend Laravel Container (Jika Ingin Pakai Docker)
File container Laravel tetap tersedia di repo (`Dockerfile`, `docker/nginx.conf`, `docker/start.sh`, `render.yaml`) apabila suatu saat ingin menjalankan backend Laravel PHP 8.3 di **Hugging Face Spaces (Docker, gratis tanpa kartu)**, **VPS**, atau **Render / Azure** bersama MySQL/PostgreSQL (**TiDB Cloud** / **Neon**).

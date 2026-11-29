# Panduan Deploy ScaleVerse Studio (Gratis & Online)

## 1. Arsitektur Produksi Gratis
- **Frontend (Flutter Web):** **Cloudflare Workers Static Assets** (`*.workers.dev`) — gratis permanen, HTTPS otomatis, tidak pernah *sleep*.
- **Backend API (Laravel 12):**
  - **Mode Cepat (Demo / Uji Coba):** Backend lokal diarahkan lewat **Cloudflare Quick Tunnel** (`https://*.trycloudflare.com`) selama laptop menyala.
  - **Mode Permanen 24 Jam (Gratis):** Deploy repo ini ke **Render.com** (Free Web Service memakai `Dockerfile` + `render.yaml`) dengan database gratis **TiDB Cloud Serverless** (kompatibel MySQL) atau **Neon** (PostgreSQL).

---

## 2. Cara Deploy Backend Permanen 24 Jam di Render.com (Gratis)
1. **Buat Database Gratis (Pilih Salah Satu):**
   - **TiDB Cloud Serverless (MySQL):** Buat cluster gratis, buat database `scaleverse_studio`, lalu catat `Host`, `Port` (`4000`), `Username`, dan `Password`.
   - **Neon.tech (PostgreSQL):** Buat project gratis, ubah `DB_CONNECTION=pgsql` dan `DB_PORT=5432` pada env Render.
2. **Push Project Ini ke GitHub:**
   - Pastikan `Dockerfile`, `docker/nginx.conf`, `docker/start.sh`, dan `render.yaml` ikut ter-commit.
3. **Deploy di Render.com:**
   - Login ke Render -> **New +** -> **Blueprint** (atau **Web Service** -> pilih repo GitHub -> Runtime **Docker** -> Plan **Free**).
   - Isi Environment Variables database (`DB_HOST`, `DB_PORT`, `DB_DATABASE`, `DB_USERNAME`, `DB_PASSWORD`). `APP_KEY` dibuat otomatis.
   - Setelah status **Live**, buka `https://<nama-service>.onrender.com/api/v1/health` untuk memastikan API aktif.
   - **Penting:** Setelah seeding awal selesai, ubah `SEED_ON_BOOT` menjadi `false` di dashboard Render.

---

## 3. Sambungkan Frontend Cloudflare ke URL Render Permanen
Setelah URL backend Render aktif (misalnya `https://scaleverse-studio-api.onrender.com`):

1. **Build ulang Flutter Web:**
   ```powershell
   cd mobile
   flutter build web --release --dart-define=API_BASE_URL=https://scaleverse-studio-api.onrender.com/api/v1
   ```
2. **Deploy ulang hasil `mobile/build/web` ke Cloudflare Workers** (atau hubungkan `mobile/build/web` lewat `npx wrangler deploy` / Cloudflare dashboard / `cf`).

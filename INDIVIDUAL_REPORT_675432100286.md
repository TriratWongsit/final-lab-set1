# INDIVIDUAL_REPORT_675432100286.md

## ข้อมูลผู้จัดทำ
- **ชื่อ-นามสกุล:** นายตรัยรัตน์ วงษ์สิทธิ์
- **รหัสนักศึกษา:** 67543210028-6
- **รายวิชา:** ENGSE207 Software Architecture
- **งาน:** Final Lab ชุดที่ 1

---

## ขอบเขตงานที่รับผิดชอบ

| ส่วนงาน | ไฟล์หลัก |
|---|---|
| Auth Service | `auth-service/src/routes/auth.js`, `src/middleware/jwtUtils.js`, `src/index.js` |
| Nginx (HTTPS + Proxy) | `nginx/nginx.conf`, `nginx/Dockerfile` |
| SSL Certificate Script | `scripts/gen-certs.sh` |
| Database Schema + Seed | `db/init.sql` |
| Docker Compose | `docker-compose.yml` |

---

## สิ่งที่ได้ดำเนินการด้วยตนเอง

### 1. Auth Service
- เขียน `POST /api/auth/login` ให้ตรวจสอบ email/password กับ seed users ใน PostgreSQL ด้วย `bcryptjs`
- ใช้เทคนิค **timing-safe compare** (DUMMY_HASH) เพื่อป้องกัน timing attack กรณี email ไม่มีในระบบ
- เขียน `GET /api/auth/verify` และ `GET /api/auth/me` สำหรับตรวจสอบ JWT
- เขียน `logEvent()` helper ที่ส่ง log แบบ fire-and-forget ไปที่ log-service ผ่าน Docker network
- ตั้งค่า retry loop รอ PostgreSQL พร้อมก่อน listen port

### 2. Nginx Configuration
- ตั้งค่า HTTP → HTTPS redirect (port 80 → 443)
- ตั้งค่า SSL ด้วย `TLSv1.2 TLSv1.3` และ security headers (`HSTS`, `X-Frame-Options`, `X-Content-Type-Options`)
- ตั้งค่า rate limiting 2 zone: `login_limit` (5 req/min) สำหรับ `/api/auth/login` และ `api_limit` (30 req/min) สำหรับ endpoint อื่น
- Block `POST /api/logs/internal` จากภายนอกด้วย `return 403`
- ตั้งค่า reverse proxy ส่งต่อ `X-Real-IP` และ `X-Forwarded-Proto` ให้ services

### 3. Database
- ออกแบบ schema 3 ตาราง: `users`, `tasks`, `logs` พร้อม constraints และ index
- สร้าง bcrypt hash สำหรับ seed users ทั้ง 3 บัญชี (alice / bob / admin)
- เพิ่ม seed tasks ตัวอย่างสำหรับทดสอบ

### 4. Docker Compose
- กำหนด `depends_on` + `healthcheck` ให้ services รอ postgres พร้อมก่อนเริ่ม
- กำหนด `taskboard-net` bridge network สำหรับ internal communication
- ตั้งค่า environment variables ผ่าน `.env` file

---

## ปัญหาที่พบและวิธีการแก้ไข

### ปัญหาที่ 1: Nginx ไม่พบ cert.pem เมื่อ build
เมื่อ build image ครั้งแรกโดยไม่ได้รัน `gen-certs.sh` ก่อน Nginx Dockerfile `COPY certs/` ล้มเหลวเพราะไม่มีไฟล์

**วิธีแก้:** เพิ่มไฟล์ `nginx/certs/.gitkeep` และระบุใน README ว่าต้องรัน `gen-certs.sh` ก่อน `docker compose up` เสมอ

### ปัญหาที่ 2: Auth Service เริ่มก่อน PostgreSQL พร้อม
แม้ตั้ง `depends_on: postgres: condition: service_healthy` แล้ว แต่ช่วงแรก pg ยังไม่รับ connection

**วิธีแก้:** เพิ่ม retry loop ใน `src/index.js` ที่ลอง `SELECT 1` ซ้ำสูงสุด 10 ครั้ง ทุก 3 วินาที ก่อน listen port

---

## สิ่งที่ได้เรียนรู้จากงานนี้

- **TLS Termination:** การให้ Nginx รับผิดชอบ HTTPS แทน service ทำให้ backend services เป็น HTTP ธรรมดา ลดความซับซ้อนของแต่ละ service
- **JWT Flow:** เข้าใจว่า JWT ประกอบด้วย Header + Payload + Signature และค่า `sub`, `role` ใน payload ถูกใช้โดย task-service และ log-service โดยไม่ต้องถาม DB ทุกครั้ง
- **Rate Limiting ด้วย Nginx:** `limit_req_zone` และ `burst` ช่วยจำกัด brute-force โดยไม่ต้องเขียน code ใน application
- **Timing Attack Prevention:** กรณี email ไม่มีในระบบ ถ้า return ทันทีโดยไม่ hash จะทำให้ผู้โจมตีรู้ว่า email นั้นไม่มี ต้องใช้ dummy hash เพื่อให้ response time เท่ากัน

---

## แนวทางการพัฒนาต่อไปใน Set 2

- **แยก Database ต่อ service** (Database per Service pattern) เพื่อลด coupling ระหว่าง auth, task และ log service
- **เพิ่ม Refresh Token** เพื่อลดความเสี่ยงกรณี access token หลุด
- **ย้ายขึ้น Cloud** เปลี่ยน self-signed cert เป็น Let's Encrypt หรือใช้ managed SSL ของ cloud provider
- **เพิ่ม Container Registry** เช่น push image ขึ้น Docker Hub หรือ GitHub Container Registry เพื่อ deploy บน remote server ได้

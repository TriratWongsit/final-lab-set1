# ENGSE207 Software Architecture  
## README — Final Lab Set 1: Microservices + HTTPS + Lightweight Logging

> เอกสารฉบับนี้ใช้เป็น `README.md` สำหรับ repository ของ **Final Lab Set 1**

---

## 1. ข้อมูลรายวิชาและสมาชิก

**รายวิชา:** ENGSE207 Software Architecture  
**ชื่องาน:** Final Lab — ชุดที่ 1: Microservices + HTTPS + Lightweight Logging  

**สมาชิกในกลุ่ม**
| ลำดับ | ชื่อ-นามสกุล | รหัสนักศึกษา |
|---|---|---|
| 1 | นายตรัยรัตน์ วงษ์สิทธิ์ | 67543210028-6 |
| 2 | นางสาวอภิรญา สายนาคำ | 67543210075-7 |

**Repository:** `final-lab-set1/`

---

## 2. ภาพรวมของระบบ

Final Lab ชุดที่ 1 เป็นการพัฒนาระบบ Task Board แบบ Microservices โดยเน้นหัวข้อสำคัญดังนี้

- การทำงานแบบแยก service
- การใช้ Nginx เป็น API Gateway
- การเปิดใช้งาน HTTPS ด้วย Self-Signed Certificate (สร้างอัตโนมัติตอน Docker build)
- การยืนยันตัวตนด้วย JWT
- การจัดเก็บ log แบบ Lightweight Logging ผ่าน Log Service
- การเชื่อมต่อ Frontend กับ Backend ผ่าน HTTPS

งานชุดนี้ **ไม่มี Register** และใช้เฉพาะ **Seed Users** ที่กำหนดไว้ในฐานข้อมูล

---

## 3. วัตถุประสงค์ของงาน

งานนี้มีจุดมุ่งหมายเพื่อฝึกให้นักศึกษาสามารถ

- ออกแบบระบบแบบ Microservices ในระดับพื้นฐาน
- ใช้ Nginx เป็น reverse proxy และ TLS termination
- ใช้ JWT สำหรับ authentication ระหว่าง frontend และ backend
- ออกแบบ logging flow ผ่าน REST API และจัดเก็บ log ลงฐานข้อมูล
- ใช้ Docker Compose เพื่อรวมทุก service ให้ทำงานร่วมกันได้

---

## 4. Architecture Overview

```text
Browser / Postman
       │
       │ HTTPS :443  (HTTP :80 → redirect HTTPS)
       ▼
┌─────────────────────────────────────────────────────────────┐
│  Nginx (API Gateway + TLS Termination + Rate Limiter)       │
│                                                             │
│  /api/auth/*         → auth-service:3001                    │
│  /api/tasks/*        → task-service:3002  [JWT required]    │
│  /api/logs/internal  → BLOCKED (403)                        │
│  /api/logs/*         → log-service:3003   [admin JWT only]  │
│  /                   → frontend:80                          │
└──────┬───────────────┬──────────────────┬───────────────────┘
       │               │                  │
       ▼               ▼                  ▼
  auth-service    task-service       log-service
    :3001            :3002              :3003
       │               │                  │
       └───────────────┴──────────────────┘
                       │
              PostgreSQL :5432
              (shared database)
              • users table
              • tasks table
              • logs  table
```

### Services ที่ใช้ในระบบ
| Service | Port | หน้าที่ |
|---|---|---|
| **nginx** | 80, 443 | API Gateway, HTTPS, rate limiting |
| **frontend** | 80 | Task Board UI และ Log Dashboard |
| **auth-service** | 3001 | Login, Verify, Me |
| **task-service** | 3002 | CRUD Tasks + JWT guard |
| **log-service** | 3003 | รับและแสดง logs (admin only) |
| **postgres** | 5432 | shared database |

---

## 5. โครงสร้าง Repository

```text
final-lab-set1/
├── README.md
├── TEAM_SPLIT.md
├── INDIVIDUAL_REPORT_675432100286.md
├── INDIVIDUAL_REPORT_675432100757.md
├── docker-compose.yml
├── .env.example
├── .gitignore
├── nginx/
│   ├── Dockerfile          ← สร้าง SSL cert อัตโนมัติตอน build
│   └── nginx.conf
├── frontend/
│   ├── Dockerfile
│   ├── index.html          ← Task Board UI + JWT Inspector
│   └── logs.html           ← Log Dashboard (admin only)
├── auth-service/
│   ├── Dockerfile
│   ├── package.json
│   └── src/
│       ├── index.js
│       ├── routes/auth.js
│       ├── middleware/jwtUtils.js
│       └── db/db.js
├── task-service/
│   ├── Dockerfile
│   ├── package.json
│   └── src/
│       ├── index.js
│       ├── routes/tasks.js
│       ├── middleware/authMiddleware.js
│       ├── middleware/jwtUtils.js
│       └── db/db.js
├── log-service/
│   ├── Dockerfile
│   ├── package.json
│   └── src/index.js
├── db/
│   └── init.sql            ← Schema + Seed Users (bcrypt hash พร้อมใช้)
├── scripts/
│   └── gen-certs.sh        ← สำหรับ Linux/macOS (Windows ไม่จำเป็น)
└── screenshots/
    └── (ภาพหลักฐาน 12 รูป)
```

---

## 6. เทคโนโลยีที่ใช้

- Node.js / Express.js
- PostgreSQL 15
- Nginx 1.25
- Docker / Docker Compose
- HTML / CSS / JavaScript (Vanilla)
- JWT (jsonwebtoken)
- bcryptjs

---

## 7. การตั้งค่าและการรันระบบ

### 7.1 สร้างไฟล์ `.env`
```bash
cp .env.example .env
```

ค่าใน `.env.example`:
```env
POSTGRES_DB=taskboard
POSTGRES_USER=admin
POSTGRES_PASSWORD=secret123
JWT_SECRET=engse207-super-secret-change-me
JWT_EXPIRES=1h
```

### 7.2 รันระบบ

> **หมายเหตุ:** ไม่จำเป็นต้องรัน `gen-certs.sh` ก่อน เพราะ Nginx Dockerfile สร้าง SSL certificate ให้อัตโนมัติตอน `docker compose up --build`

```bash
docker compose up --build
```

**Windows PowerShell:**
```powershell
copy .env.example .env
docker compose up --build
```

### 7.3 รีเซ็ตฐานข้อมูล (ถ้าต้องการเริ่มใหม่)
```bash
docker compose down -v
docker compose up --build
```

### 7.4 เปิดใช้งานผ่าน Browser
- **Task Board:** `https://localhost`
- **Log Dashboard:** `https://localhost/logs.html`

> หมายเหตุ: เนื่องจากใช้ self-signed certificate browser จะขึ้นคำเตือนด้านความปลอดภัย ให้กด **Advanced → Proceed to localhost** เพื่อเข้าทดสอบ

---

## 8. Seed Users สำหรับทดสอบ

| Username | Email | Password | Role |
|---|---|---|---|
| alice | alice@lab.local | alice123 | member |
| bob | bob@lab.local | bob456 | member |
| admin | admin@lab.local | adminpass | admin |

> bcrypt hash ในไฟล์ `db/init.sql` พร้อมใช้งานแล้ว ไม่ต้อง generate ใหม่

---

## 9. API Summary

### Auth Service (port 3001)
| Method | Path | Auth | หน้าที่ |
|---|---|---|---|
| POST | /api/auth/login | ❌ | Login → JWT |
| GET | /api/auth/verify | ❌ | ตรวจสอบ JWT |
| GET | /api/auth/me | ✅ JWT | ข้อมูลผู้ใช้ปัจจุบัน |
| GET | /api/auth/health | ❌ | Health check |

### Task Service (port 3002)
| Method | Path | Auth | หน้าที่ |
|---|---|---|---|
| GET | /api/tasks/health | ❌ | Health check |
| GET | /api/tasks/ | ✅ JWT | ดู tasks (admin เห็นทั้งหมด) |
| POST | /api/tasks/ | ✅ JWT | สร้าง task ใหม่ |
| PUT | /api/tasks/:id | ✅ JWT | แก้ไข task |
| DELETE | /api/tasks/:id | ✅ JWT | ลบ task |

### Log Service (port 3003)
| Method | Path | Auth | หน้าที่ |
|---|---|---|---|
| POST | /api/logs/internal | ❌ (internal) | รับ log จาก services อื่น |
| GET | /api/logs/ | ✅ admin JWT | ดึง logs ทั้งหมด |
| GET | /api/logs/stats | ✅ admin JWT | สถิติ logs |
| GET | /api/logs/health | ❌ | Health check |

---

## 10. การทดสอบระบบ

### ลำดับการทดสอบ
1. รัน `docker compose up --build`
2. เปิด `https://localhost`
3. Login ด้วย seed users
4. สร้าง task ใหม่
5. ดูรายการ task
6. แก้ไข task
7. ลบ task
8. ทดสอบกรณีไม่มี JWT → ต้องได้ `401`
9. ทดสอบ Log Dashboard (login เป็น admin)
10. ทดสอบ rate limiting ของ login (> 5 ครั้ง/นาที → `429`)

### ตัวอย่าง curl
```bash
BASE="https://localhost"

# Login และรับ token
TOKEN=$(curl -sk -X POST $BASE/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"alice@lab.local","password":"alice123"}' \
  | python3 -c "import sys,json; print(json.load(sys.stdin)['token'])")

# ดู tasks
curl -sk $BASE/api/tasks/ -H "Authorization: Bearer $TOKEN"

# สร้าง task
curl -sk -X POST $BASE/api/tasks/ \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"title":"Test Task","priority":"high"}'

# ทดสอบไม่มี JWT → 401
curl -sk $BASE/api/tasks/

# Admin ดู logs
ADMIN_TOKEN=$(curl -sk -X POST $BASE/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"admin@lab.local","password":"adminpass"}' \
  | python3 -c "import sys,json; print(json.load(sys.stdin)['token'])")
curl -sk $BASE/api/logs/ -H "Authorization: Bearer $ADMIN_TOKEN"
```

---

## 11. Screenshots ที่แนบในงาน

โฟลเดอร์ `screenshots/` ของกลุ่มนี้ประกอบด้วยภาพดังต่อไปนี้

| ไฟล์ | รายการทดสอบ |
|---|---|
| `01_docker_running.png` | docker compose up สำเร็จ ทุก container healthy |
| `02_https_browser.png` | เปิด https://localhost ได้ (cert warning) |
| `03_login_success.png` | Login สำเร็จ ได้ JWT token |
| `04_login_fail.png` | Login ผิด password → 401 |
| `05_create_task.png` | POST /api/tasks/ → 201 Created |
| `06_get_tasks.png` | GET /api/tasks/ → 200 task list |
| `07_update_task.png` | PUT /api/tasks/:id → 200 Updated |
| `08_delete_task.png` | DELETE /api/tasks/:id → 200 Deleted |
| `09_no_jwt_401.png` | GET /api/tasks/ ไม่มี JWT → 401 |
| `10_logs_api.png` | GET /api/logs/ (admin) → log entries |
| `11_rate_limit.png` | Login เร็วเกิน 5 ครั้ง/นาที → 429 |
| `12_frontend_screenshot.png` | หน้า Task Board และ Log Dashboard |

---

## 12. การแบ่งงานของทีม

รายละเอียดการแบ่งงานของสมาชิกอยู่ในไฟล์ `TEAM_SPLIT.md`

รายงานรายบุคคลของสมาชิกแต่ละคน:
- `INDIVIDUAL_REPORT_675432100286.md` — นายตรัยรัตน์ วงษ์สิทธิ์
- `INDIVIDUAL_REPORT_675432100757.md` — นางสาวอภิรญา สายนาคำ

---

## 13. ปัญหาที่พบและแนวทางแก้ไข

| ปัญหา | สาเหตุ | แนวทางแก้ไข |
|---|---|---|
| Nginx crash ตอน start | ไม่มี cert.pem ใน `nginx/certs/` | แก้ Dockerfile ให้ `RUN openssl` สร้าง cert อัตโนมัติตอน build |
| Auth service เริ่มก่อน PostgreSQL พร้อม | Docker healthcheck ยังไม่ทัน | เพิ่ม retry loop `SELECT 1` ใน `src/index.js` สูงสุด 10 ครั้ง |
| Frontend เรียก API แล้วได้ CORS error | เปิด HTML ผ่าน `file://` โดยตรง | ใช้ `const API = ''` (relative URL) ให้ทุก request ผ่าน Nginx |
| Task service ล้มเหลวเมื่อ log-service ไม่พร้อม | `logEvent()` await แล้ว throw | เปลี่ยนเป็น fire-and-forget (ครอบ try/catch ไม่ rethrow) |

---

## 14. ข้อจำกัดของระบบ

- ใช้ self-signed certificate สำหรับการพัฒนา ไม่เหมาะสำหรับ production จริง
- ใช้ shared database เพียง 1 ก้อน ทำให้ services มี coupling กัน
- ยังไม่มีระบบ register (ใช้เฉพาะ seed users)
- Logging เป็นแบบ lightweight ไม่ใช่ centralized observability platform เต็มรูปแบบ
- เหมาะสำหรับการเรียนรู้ architecture ระดับพื้นฐานและการต่อยอดไป Set 2

---

## 15. การต่อยอดไปยัง Set 2

งาน Set 1 เป็นพื้นฐานสำคัญสำหรับ Set 2 โดยประเด็นที่จะต่อยอด ได้แก่

- เพิ่ม Register API และ User Service
- เปลี่ยนจาก shared DB ไปเป็น database-per-service
- Deploy บน Cloud (Railway / Render / VPS)
- เพิ่ม Refresh Token เพื่อความปลอดภัยมากขึ้น
- ออกแบบ gateway strategy สำหรับหลาย service

---

## 16. ภาคผนวก

### ไฟล์สำคัญใน repository
| ไฟล์ | หน้าที่ |
|---|---|
| `docker-compose.yml` | รวมทุก service |
| `nginx/nginx.conf` | HTTPS, rate limit, reverse proxy |
| `nginx/Dockerfile` | สร้าง SSL cert อัตโนมัติ |
| `db/init.sql` | Schema + Seed Users |
| `auth-service/src/routes/auth.js` | Login, Verify, Me |
| `task-service/src/routes/tasks.js` | CRUD Tasks |
| `task-service/src/middleware/authMiddleware.js` | JWT Guard |
| `log-service/src/index.js` | รับและแสดง logs |
| `frontend/index.html` | Task Board UI |
| `frontend/logs.html` | Log Dashboard |

---

> เอกสารฉบับนี้เป็น README สำหรับงาน Final Lab Set 1  
> จัดทำโดย นายตรัยรัตน์ วงษ์สิทธิ์ และ นางสาวอภิรญา สายนาคำ  
> รายวิชา ENGSE207 Software Architecture | มหาวิทยาลัยเทคโนโลยีราชมงคลล้านนา

# ENGSE207 Software Architecture
# Final Lab — ชุดที่ 1: Microservices + HTTPS + Basic Logging

> **รูปแบบงาน:** งานกลุ่ม กลุ่มละ 2 คน  
> **คะแนนเต็ม:** 100 คะแนน (95 + Bonus 5)  
> **วิธีส่งงาน:** ส่งผ่าน Git Repository เท่านั้น

---

## ภาพรวมระบบ

Task Board Microservices พร้อม HTTPS, JWT Authentication และ Lightweight Logging เก็บลงฐานข้อมูลผ่าน REST API

```
Browser / Postman
       │ HTTPS :443  (HTTP :80 → redirect HTTPS)
       ▼
┌─────────────────────────────────────────────────────┐
│  🛡️ Nginx (API Gateway + TLS Termination)           │
│  /api/auth/*        → auth-service:3001             │
│  /api/tasks/*       → task-service:3002  [JWT]      │
│  /api/logs/internal → BLOCKED (403)                 │
│  /api/logs/*        → log-service:3003  [admin JWT] │
│  /                  → frontend:80                   │
└──────┬──────────────┬────────────────┬──────────────┘
       ▼              ▼                ▼
  auth-service   task-service    log-service
    :3001           :3002           :3003
       └──────────────┴────────────────┘
                      │
               PostgreSQL :5432
```

---

## Seed Users

| Username | Email | Password | Role |
|---|---|---|---|
| alice | alice@lab.local | alice123 | member |
| bob | bob@lab.local | bob456 | member |
| admin | admin@lab.local | adminpass | admin |

---

## วิธีรันระบบ

```bash
# 1. Clone repo
git clone <your-repo-url>
cd final-lab-set1

# 2. สร้าง .env
cp .env.example .env

# 3. สร้าง SSL certificate
chmod +x scripts/gen-certs.sh
./scripts/gen-certs.sh

# 4. Build และรัน
docker compose up --build

# 5. เปิด browser
#    https://localhost      (Task Board — มี cert warning → กด Advanced → Proceed)
#    https://localhost/logs.html  (Log Dashboard — ต้อง login เป็น admin)
#    http://localhost       → redirect ไป HTTPS อัตโนมัติ

# รีเซ็ต DB (เริ่มใหม่)
docker compose down -v && docker compose up --build
```

---

## โครงสร้างโปรเจกต์

```
final-lab-set1/
├── README.md
├── docker-compose.yml
├── .env.example
├── .gitignore
├── TEAM_SPLIT.md
├── INDIVIDUAL_REPORT_TEMPLATE.md
├── nginx/
│   ├── nginx.conf
│   ├── Dockerfile
│   └── certs/          ← gen-certs.sh จะสร้าง cert.pem + key.pem ที่นี่
├── frontend/
│   ├── Dockerfile
│   ├── index.html      ← Task Board UI
│   └── logs.html       ← Log Dashboard (admin only)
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
│   └── init.sql
├── scripts/
│   └── gen-certs.sh
└── screenshots/
    └── (ใส่ screenshot 12 รูปที่นี่)
```

---

## API Endpoints

### Auth Service (port 3001)
| Method | Path | Auth | หน้าที่ |
|---|---|---|---|
| POST | /api/auth/login | ❌ | Login → JWT |
| GET  | /api/auth/verify | ❌ | ตรวจ JWT |
| GET  | /api/auth/me | ✅ JWT | ข้อมูลผู้ใช้ |
| GET  | /api/auth/health | ❌ | Health check |

### Task Service (port 3002)
| Method | Path | Auth | หน้าที่ |
|---|---|---|---|
| GET    | /api/tasks/ | ✅ JWT | ดู tasks |
| POST   | /api/tasks/ | ✅ JWT | สร้าง task |
| PUT    | /api/tasks/:id | ✅ JWT | แก้ไข task |
| DELETE | /api/tasks/:id | ✅ JWT | ลบ task |
| GET    | /api/tasks/health | ❌ | Health check |

### Log Service (port 3003)
| Method | Path | Auth | หน้าที่ |
|---|---|---|---|
| POST | /api/logs/internal | ❌ (internal) | รับ log จาก services |
| GET  | /api/logs/ | ✅ admin JWT | ดึง logs |
| GET  | /api/logs/stats | ✅ admin JWT | สถิติ logs |
| GET  | /api/logs/health | ❌ | Health check |

---

## Test Commands (curl)

```bash
BASE="https://localhost"

# Login (alice)
TOKEN=$(curl -sk -X POST $BASE/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"alice@lab.local","password":"alice123"}' \
  | python3 -c "import sys,json; print(json.load(sys.stdin)['token'])")

# สร้าง Task
curl -sk -X POST $BASE/api/tasks/ \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"title":"Test Task","priority":"high"}'

# ดู Tasks
curl -sk $BASE/api/tasks/ -H "Authorization: Bearer $TOKEN"

# ไม่มี JWT → 401
curl -sk $BASE/api/tasks/

# Login เป็น admin แล้วดู logs
ADMIN_TOKEN=$(curl -sk -X POST $BASE/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"admin@lab.local","password":"adminpass"}' \
  | python3 -c "import sys,json; print(json.load(sys.stdin)['token'])")
curl -sk $BASE/api/logs/ -H "Authorization: Bearer $ADMIN_TOKEN"
```

---

## Log Events ที่บันทึก

| Event | Service | Level |
|---|---|---|
| LOGIN_SUCCESS | auth-service | INFO |
| LOGIN_FAILED  | auth-service | WARN |
| JWT_INVALID   | task-service | ERROR |
| TASK_CREATED  | task-service | INFO |
| TASK_DELETED  | task-service | INFO |

---

*ENGSE207 Software Architecture | มหาวิทยาลัยเทคโนโลยีราชมงคลล้านนา*

# TEAM_SPLIT.md

## ข้อมูลกลุ่ม
- รายวิชา: ENGSE207 Software Architecture
- งาน: Final Lab — ชุดที่ 1: Microservices + HTTPS + Basic Logging

## รายชื่อสมาชิก
| ลำดับ | ชื่อ-นามสกุล | รหัสนักศึกษา |
|---|---|---|
| 1 | นายตรัยรัตน์ วงษ์สิทธิ์ | 67543210028-6 |
| 2 | นางสาวอภิรญา สายนาคำ | 67543210075-7 |

---

## การแบ่งงานหลัก

### สมาชิกคนที่ 1: นายตรัยรัตน์ วงษ์สิทธิ์ (67543210028-6)
รับผิดชอบงานหลักดังต่อไปนี้
- **Auth Service** — เขียน login route, JWT utils (`generateToken`, `verifyToken`), `logEvent()` helper
- **Nginx** — ตั้งค่า HTTPS reverse proxy, rate limiting, block `/api/logs/internal`
- **SSL Certificate** — สร้าง self-signed cert ด้วย `scripts/gen-certs.sh`
- **Database** — เขียน `db/init.sql` (schema + seed users bcrypt hash)
- **Docker Compose** — ตั้งค่า service dependencies, healthcheck, network

### สมาชิกคนที่ 2: นางสาวอภิรญา สายนาคำ (67543210075-7)
รับผิดชอบงานหลักดังต่อไปนี้
- **Task Service** — เขียน CRUD routes, `authMiddleware.js`, JWT guard
- **Log Service** — เขียน `POST /api/logs/internal`, `GET /api/logs/`, `GET /api/logs/stats`
- **Frontend** — พัฒนา `index.html` (Task Board UI + JWT Inspector) และ `logs.html` (Log Dashboard)
- **Integration Testing** — ทดสอบ API ด้วย curl/Postman, จัดทำ screenshots

---

## งานที่ดำเนินการร่วมกัน
- ออกแบบ Architecture diagram และ service flow
- ทดสอบระบบแบบ end-to-end (`docker compose up --build`)
- จัดทำ README และ screenshots ครบ 12 รูป
- ตรวจสอบ JWT flow, HTTPS redirect และ rate limit ร่วมกัน

---

## เหตุผลในการแบ่งงาน
แบ่งตาม **service boundary** ควบคู่กับความรับผิดชอบด้าน security และ infrastructure โดยสมาชิกคนที่ 1 ดูแลฝั่ง authentication และ infrastructure (Nginx/SSL/DB) ส่วนสมาชิกคนที่ 2 ดูแลฝั่ง business logic (Task/Log) และ Frontend ที่ต้องเชื่อมต่อกับทุก service

---

## สรุปการเชื่อมโยงงานของสมาชิก

```
นายตรัยรัตน์ (Auth + Nginx + DB)
        │
        │ JWT Secret ร่วมกัน (JWT_SECRET ใน .env)
        │ DB Schema ร่วมกัน (users, tasks, logs tables)
        ▼
นางสาวอภิรญา (Task + Log + Frontend)
        │
        │ Task Service เรียก Log Service ผ่าน HTTP internal
        │ Frontend เรียกทุก API ผ่าน Nginx (relative URL)
        ▼
    ระบบที่สมบูรณ์
```

จุดที่ต้องประสานงานร่วมกัน:
- `JWT_SECRET` ต้องตรงกันทุก service (auth / task / log)
- `DB_*` environment variables ต้องตรงกับ `db/init.sql`
- Nginx routing path ต้องตรงกับ Express routes ของแต่ละ service
- `logEvent()` ใน auth-service และ task-service ต้องส่ง payload ตรงกับ schema ของ log-service

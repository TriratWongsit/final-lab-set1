# INDIVIDUAL_REPORT_675432100757.md

## ข้อมูลผู้จัดทำ
- **ชื่อ-นามสกุล:** นางสาวอภิรญา สายนาคำ
- **รหัสนักศึกษา:** 67543210075-7
- **รายวิชา:** ENGSE207 Software Architecture
- **งาน:** Final Lab ชุดที่ 1

---

## ขอบเขตงานที่รับผิดชอบ

| ส่วนงาน | ไฟล์หลัก |
|---|---|
| Task Service | `task-service/src/routes/tasks.js`, `src/middleware/authMiddleware.js`, `src/index.js` |
| Log Service | `log-service/src/index.js` |
| Frontend — Task Board | `frontend/index.html` |
| Frontend — Log Dashboard | `frontend/logs.html` |
| Integration Testing | ทดสอบ curl/Postman + screenshots |

---

## สิ่งที่ได้ดำเนินการด้วยตนเอง

### 1. Task Service
- เขียน `authMiddleware.js` ที่ตรวจสอบ `Authorization: Bearer <token>` และเรียก `verifyToken()` ก่อนอนุญาตให้เข้าถึง routes
- เขียน CRUD endpoints ครบ: `GET /`, `POST /`, `PUT /:id`, `DELETE /:id`
- ใช้ logic ว่า admin เห็น tasks ทั้งหมด ส่วน member เห็นเฉพาะ tasks ของตนเอง (filter ด้วย `user_id`)
- เพิ่ม `logEvent()` ส่ง `TASK_CREATED` และ `TASK_DELETED` ไปที่ log-service แบบ fire-and-forget

### 2. Log Service
- เขียน `POST /api/logs/internal` รับ log จาก auth-service และ task-service แล้วบันทึกลง `logs` table
- เขียน `GET /api/logs/` พร้อม query params `?service=`, `?level=`, `?limit=`, `?offset=` สำหรับ filter
- เขียน `GET /api/logs/stats` รวม aggregation 4 ชุด (by_level, by_service, top_events, last_24h) ด้วย `Promise.all`
- เพิ่ม `requireAdmin` middleware ตรวจ JWT และ role ก่อนอนุญาต GET endpoints

### 3. Frontend — index.html (Task Board)
- ออกแบบ UI ด้วย dark theme CSS variables ให้รองรับ mobile
- Login form เชื่อมต่อ `POST /api/auth/login` และเก็บ JWT ใน `localStorage`
- แสดง Task cards พร้อม status chip / priority chip / owner badge
- Create / Edit modal สำหรับ CRUD tasks
- JWT Inspector แสดง decoded header + payload + expiry time
- Auto-login จาก `localStorage` เมื่อ refresh หน้า

### 4. Frontend — logs.html (Log Dashboard)
- Login overlay ตรวจ role admin ก่อนแสดง dashboard
- Stats cards แสดงยอดรวม INFO / WARN / ERROR
- Filter bar กรองตาม service, level, และ search แบบ real-time (client-side)
- Log table แสดง 200 รายการล่าสุด พร้อม auto-refresh ทุก 5 วินาที

---

## ปัญหาที่พบและวิธีการแก้ไข

### ปัญหาที่ 1: Task Service เรียก Log Service แต่ log-service ยังไม่พร้อม
ช่วง startup ระบบ task-service อาจพยายามส่ง log ก่อนที่ log-service จะพร้อม ทำให้ `fetch()` throw error และ task request ล้มเหลวทั้งหมด

**วิธีแก้:** ครอบ `fetch()` ใน `logEvent()` ด้วย `try/catch` และไม่ `await` error ออกมา (fire-and-forget) ระบบ task ยังทำงานได้แม้ log-service ไม่ตอบ

### ปัญหาที่ 2: Frontend เรียก API แล้วได้ CORS error
ระหว่างพัฒนาเปิด `index.html` โดยตรง (file://) แล้วเรียก `https://localhost` ทำให้ browser block CORS

**วิธีแก้:** ใช้ `const API = ''` (relative URL) แทน absolute URL ทำให้ทุก request ผ่าน Nginx ซึ่งอยู่ origin เดียวกัน ไม่มี CORS issue

---

## สิ่งที่ได้เรียนรู้จากงานนี้

- **JWT Guard Middleware:** การแยก `authMiddleware.js` ออกมาต่างหากทำให้ routes สะอาดและนำ middleware กลับมาใช้ซ้ำได้ง่าย เพียง `router.use(requireAuth)` บรรทัดเดียว
- **Role-Based Access Control (RBAC):** ใช้ `req.user.role` จาก JWT payload แยก logic admin/member ได้โดยไม่ต้อง query DB เพิ่ม
- **Log Service Pattern:** การแยก logging ออกเป็น service ต่างหากช่วยให้ทุก service ส่ง log ในรูปแบบเดียวกัน และ admin ดูรวมได้จากที่เดียว
- **Shared Database Trade-off:** การใช้ DB เดียวร่วมกันช่วยให้ task-service JOIN กับ users table ได้ง่าย แต่ส่งผลให้ services มี coupling กัน ซึ่งควรแก้ใน Set 2

---

## แนวทางการพัฒนาต่อไปใน Set 2

- **แยก Database ต่อ service** เพื่อให้แต่ละ service deploy และ scale ได้อิสระ
- **เพิ่ม Pagination** ใน Task Board UI สำหรับกรณีมี tasks จำนวนมาก
- **Log Dashboard Chart** เพิ่ม bar chart หรือ line chart แสดง trend ของ log events ตามเวลา
- **Deploy บน Cloud** เช่น push image ขึ้น Docker Hub แล้ว pull มา run บน VM หรือ managed container service

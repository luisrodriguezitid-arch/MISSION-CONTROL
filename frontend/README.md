# MISSION CONTROL: web (Angular 17)
1. Base de datos: `mysql -u root -p < ../backend/database/schema.sql && mysql -u root -p < ../backend/database/seed.sql`
2. API: `cd ../backend && npm install && npm run dev` (puerto 3000; variables DB_HOST, DB_USER, DB_PASS, DB_NAME)
3. Web: `npm install && npm start` y abre http://localhost:4200 (el proxy envía /api a localhost:3000)

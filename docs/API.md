# API de MISSION CONTROL (la que usan el juego y la web)

Base: `http://localhost:3000/api` · JSON · código en `backend/server.js`.
Los ids de planetas y misiones son **texto**: `moon`, `mars`, `asteroids`, `moon_1`, `moon_2`, `moon_3`.

| Método | Ruta | Lo usa | Qué hace |
|---|---|---|---|
| GET | /health | juego | `{status:"ok", database:"connected"}` |
| POST | /users `{name}` | juego | crea o devuelve al piloto |
| GET | /users/:id/progress | juego | misiones completadas del piloto |
| GET | /planets | juego, web | planetas |
| GET | /components | juego, web | piezas de nave (con `code`) |
| GET | /missions | juego, web | lista de misiones |
| GET | /missions/:id | juego, web | detalle completo (objetivos, requisitos, eventos) |
| POST | /ships | juego | guarda la nave `{userId,name,missionId,components:[{code,quantity}]}` |
| POST | /results | juego | guarda el resultado (`clientRef` único evita duplicados) |
| GET | /stats | web | totales |
| GET | /leaderboard | web | ranking (`?missionId=`) |
| GET | /players/:name | web | historial de un piloto |

> La API anterior de Isaías (modular, tablas en español, ids numéricos) está en `_originales/isaias_backend_y_docs/`.

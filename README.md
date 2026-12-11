# MISSION CONTROL: SPACE SIMULATOR

Juego 2D de misiones espaciales: **Godot 4.7** (juego) + **Angular** (web) + **Node/Express** (API) + **MySQL**.

```
game-godot/   El juego (ábrelo con Godot y dale F5)
web-angular/  Página web (ranking, misiones, piezas)
backend/      API Node + Express, y backend/database (schema.sql y seed.sql)
docs/         API.md y acuerdos del equipo
_originales/  Lo que entregó cada quien, sin tocar (respaldo)
```

## Probar SOLO el juego (lo más rápido)
1. Abre **Godot 4.7** → Importar → `game-godot/project.godot`.
2. F5. Escribe tu nombre → ENTRAR. Funciona sin servidor (datos locales y progreso guardado en tu PC).

## Con servidor y web (opcional)
```
mysql -u root -p < backend/database/schema.sql
mysql -u root -p < backend/database/seed.sql
cd backend && npm install && npm start      # API en :3000  (DB_PASS=tu_clave si MySQL tiene contraseña)
cd web-angular && npm install && npm start  # web en :4200
```
Si el servidor está encendido, el juego lo detecta solo ("Servidor conectado").

## Quién hizo qué (cómo quedó integrado)
| Parte | Quién | Estado en el proyecto |
|---|---|---|
| Menú, Historia, Opciones, fuente y fondos | Joaquín | Es el menú principal. Se le agregó nombre de piloto, Instrucciones y Créditos |
| Planetas (Luna, Marte, Asteroides) | Andrew | Sus imágenes se usan en la selección. Sus misiones de Marte y Asteroides están en `_originales/andrew_seleccion_planetas/scripts` (aún sin jugabilidad) |
| Constructor de naves | Enrique | Sus naves y explosión salen en el vuelo y en el constructor. La lógica del constructor es la del "rediseño" (por piezas y presupuesto) |
| Vuelo y resultados | Adolfo / rediseño | Es la jugabilidad de la Luna (3 misiones) |
| Web | Jorge / rediseño | `web-angular` conectada a la API. La de Jorge (dashboard/telemetría) está en `_originales/jorge_web_angular` |
| Backend y base de datos | Isaías / rediseño | `backend/` es la versión que el juego entiende |

## Pendiente
- Misiones jugables de Marte y Asteroides (los datos de Andrew ya están; falta programar sus objetivos en `space_exploration.gd`).
- Opciones: la pantalla de música es solo diseño.
- Esto se armó sin poder abrir Godot, así que la primera vez revisa el panel "Salida" por si sale algún aviso.

# MISSION CONTROL: juego en Godot 4

Simulador de misiones espaciales: elige una misión, construye una nave que cumpla sus requisitos y pilótala.

## Cómo abrirlo
1. Abre **Godot 4.7** (versión estándar, no .NET).
2. En el administrador de proyectos: **Importar** y elige `game-godot/project.godot`.
3. Pulsa **F5** (o el botón de play). Escena principal: `scenes/menu/menu_principal.tscn`.

Funciona **sin servidor** (usa datos locales) y **con servidor** (API en `http://localhost:3000/api`).
Para usar el servidor: `cd backend` y `npm run dev` en otra terminal. La pantalla de menú indica si encontró el servidor.

## Cómo se juega
- Menú: escribe tu nombre y pulsa JUGAR.
- Elige destino y misión (Luna tiene 3 misiones; las siguientes se desbloquean al completar la anterior).
- Constructor: agrega piezas hasta cumplir los requisitos (casillas [OK]), sin pasar la masa máxima ni tu presupuesto (= tus créditos).
- Vuelo: W / Flecha arriba = propulsor · A D / flechas = lateral · E (mantener) = extraer hielo o instalar la baliza · Esc = abortar.
- Aterriza con velocidad menor a 3 m/s (vertical y horizontal).

## Archivos
| Archivo | Qué hace |
|---|---|
| `scripts/api.gd` | Autoload `Api`: peticiones HTTP a la API |
| `scripts/game_state.gd` | Autoload `Game`: jugador, catálogo, progreso, guardado local, cálculo de la nave |
| `scripts/data.gd` | Datos locales (misma forma que la API). Actualizar si cambia `database/seed.sql` |
| `scripts/ui.gd`, `scripts/backdrop.gd` | Estilos y fondo de estrellas |
| `scenes/menu/menu_principal` | Menú, historia, instrucciones y créditos |
| `scenes/missions/planet_selection` | Selección de destino y misión |
| `scenes/ship/ship_builder` | Constructor de naves |
| `scenes/gameplay/space_exploration` | Vuelo: física, objetivos, eventos, recursos |
| `scenes/gameplay/results` | Resultados y envío a la API |

## Para ajustar el balance (en `space_exploration.gd`)
`G` gravedad · `FUEL_BURN` y `SIDE_BURN` consumo de combustible · `MAX_LAND` velocidad máxima al aterrizar ·
fórmula de empuje en `_ready` · tiempo entre eventos (`event_roll`). Valores de piezas: `scripts/data.gd` y `database/seed.sql`.

## Agregar Marte y Asteroides
1. El equipo de misiones entrega los datos y se agregan a `database/seed.sql` y a `MISSIONS` en `scripts/data.gd`.
2. Si usan objetivos nuevos (códigos distintos a land, samples, return, land_pole, ice, beacon), se programan en `space_exploration.gd`.

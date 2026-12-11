extends RefCounted
## Datos locales (modo sin conexión). Misma forma que devuelve la API (docs/api.md).
## Si cambian planetas/misiones en seed.sql, actualizar también aquí.

const PLANETS = [
    {"id": "moon", "name": "Luna", "unlockMissionId": null, "missionCount": 3},
    {"id": "mars", "name": "Marte", "unlockMissionId": "moon_3", "missionCount": 0},
    {"id": "asteroids", "name": "Asteroides", "unlockMissionId": "mars_3", "missionCount": 0},
]

const COMPONENTS = [
    {"id": 1, "code": "engine", "name": "Motor Químico Básico", "type": "motor", "description": "Motor económico y confiable.", "mass": 100, "cost": 120, "energyUse": 0, "fuelCapacity": 0, "cargoCapacity": 0, "hullStrength": 15, "thrust": 30, "energyOutput": 0},
    {"id": 2, "code": "advanced_engine", "name": "Motor Avanzado", "type": "motor", "description": "Más empuje y eficiencia.", "mass": 120, "cost": 300, "energyUse": 0, "fuelCapacity": 0, "cargoCapacity": 0, "hullStrength": 15, "thrust": 60, "energyOutput": 0},
    {"id": 3, "code": "landing_legs", "name": "Patas de Aterrizaje", "type": "estructura", "description": "Amortiguan el aterrizaje.", "mass": 40, "cost": 60, "energyUse": 0, "fuelCapacity": 0, "cargoCapacity": 0, "hullStrength": 20, "thrust": 0, "energyOutput": 0},
    {"id": 4, "code": "cargo_bay", "name": "Bodega de Carga", "type": "estructura", "description": "Almacena muestras y equipo.", "mass": 60, "cost": 80, "energyUse": 0, "fuelCapacity": 0, "cargoCapacity": 25, "hullStrength": 25, "thrust": 0, "energyOutput": 0},
    {"id": 5, "code": "drill", "name": "Taladro de Muestras", "type": "instrumento", "description": "Extrae regolito y hielo.", "mass": 50, "cost": 150, "energyUse": 10, "fuelCapacity": 0, "cargoCapacity": 0, "hullStrength": 5, "thrust": 0, "energyOutput": 0},
    {"id": 6, "code": "battery", "name": "Batería", "type": "energia", "description": "Reserva de energía; frena el consumo.", "mass": 30, "cost": 70, "energyUse": 0, "fuelCapacity": 0, "cargoCapacity": 0, "hullStrength": 5, "thrust": 0, "energyOutput": 10},
    {"id": 7, "code": "shield", "name": "Escudo Anti-micrometeoritos", "type": "proteccion", "description": "Protege el casco de impactos.", "mass": 35, "cost": 90, "energyUse": 4, "fuelCapacity": 0, "cargoCapacity": 0, "hullStrength": 10, "thrust": 0, "energyOutput": 0},
    {"id": 8, "code": "tank_small", "name": "Tanque Pequeño", "type": "tanque", "description": "Almacena poco combustible.", "mass": 40, "cost": 40, "energyUse": 0, "fuelCapacity": 30, "cargoCapacity": 0, "hullStrength": 0, "thrust": 0, "energyOutput": 0},
    {"id": 9, "code": "tank_medium", "name": "Tanque Mediano", "type": "tanque", "description": "Capacidad intermedia.", "mass": 80, "cost": 70, "energyUse": 0, "fuelCapacity": 60, "cargoCapacity": 0, "hullStrength": 0, "thrust": 0, "energyOutput": 0},
    {"id": 10, "code": "tank_large", "name": "Tanque Grande", "type": "tanque", "description": "Gran alcance, mucha masa.", "mass": 140, "cost": 110, "energyUse": 0, "fuelCapacity": 100, "cargoCapacity": 0, "hullStrength": 0, "thrust": 0, "energyOutput": 0},
    {"id": 11, "code": "solar_panel", "name": "Panel Solar", "type": "energia", "description": "Genera energía (no recarga en la sombra).", "mass": 25, "cost": 60, "energyUse": 0, "fuelCapacity": 0, "cargoCapacity": 0, "hullStrength": 0, "thrust": 0, "energyOutput": 20},
    {"id": 12, "code": "camera", "name": "Cámara Óptica", "type": "instrumento", "description": "Toma imágenes de la superficie.", "mass": 15, "cost": 50, "energyUse": 5, "fuelCapacity": 0, "cargoCapacity": 0, "hullStrength": 0, "thrust": 0, "energyOutput": 0},
    {"id": 13, "code": "antenna", "name": "Antena Básica", "type": "comunicacion", "description": "Comunicación de corto alcance.", "mass": 10, "cost": 30, "energyUse": 3, "fuelCapacity": 0, "cargoCapacity": 0, "hullStrength": 0, "thrust": 0, "energyOutput": 0},
]

const MISSIONS = [
    {
        "id": "moon_1", "planetId": "moon", "planetName": "Luna", "title": "Alunizaje de reconocimiento",
        "description": "Aterriza con suavidad en el Mar de la Tranquilidad.",
        "timeLimit": 180, "rewardCredits": 200, "unlocksMissionId": "moon_2", "rewardParts": [],
        "objectives": [{"code": "land", "text": "Aterrizar a menos de 3 m/s", "target": 1}],
        "failConditions": ["Velocidad de impacto mayor a 3 m/s", "Sin combustible antes de aterrizar", "Casco en 0"],
        "shipRequirements": {"minFuel": 40, "minCargo": 0, "minHull": 30, "requiredParts": ["engine", "landing_legs"]},
        "events": [
            {"id": "micrometeorites", "text": "Lluvia de micrometeoritos. Protege el casco.", "chance": 0.2, "duration": 8, "effect": "hull_damage_per_sec=2", "counterPart": "shield"},
        ],
    },
    {
        "id": "moon_2", "planetId": "moon", "planetName": "Luna", "title": "Recolección de regolito",
        "description": "Reúne muestras de regolito y helio-3 en los cráteres.",
        "timeLimit": 300, "rewardCredits": 450, "unlocksMissionId": "moon_3", "rewardParts": ["drill"],
        "objectives": [
            {"code": "samples", "text": "Recolectar 5 muestras", "target": 5},
            {"code": "return", "text": "Regresar al punto de aterrizaje", "target": 1},
        ],
        "failConditions": ["Se acaba el tiempo", "Combustible en 0 lejos de la base", "Casco en 0"],
        "shipRequirements": {"minFuel": 60, "minCargo": 10, "minHull": 40, "requiredParts": ["engine", "landing_legs", "cargo_bay"]},
        "events": [
            {"id": "micrometeorites", "text": "Lluvia de micrometeoritos. Protege el casco.", "chance": 0.2, "duration": 8, "effect": "hull_damage_per_sec=2", "counterPart": "shield"},
            {"id": "solar_flare", "text": "Llamarada solar: los sistemas fallan unos segundos.", "chance": 0.1, "duration": 6, "effect": "controls_disabled; energy_drain_per_sec=5", "counterPart": "battery"},
        ],
    },
    {
        "id": "moon_3", "planetId": "moon", "planetName": "Luna", "title": "Hielo del polo sur",
        "description": "Aterriza en un cráter sombreado y extrae hielo de agua.",
        "timeLimit": 420, "rewardCredits": 900, "unlocksMissionId": "mars_1", "rewardParts": ["advanced_engine"],
        "objectives": [
            {"code": "land_pole", "text": "Aterrizar en el cráter Shackleton", "target": 1},
            {"code": "ice", "text": "Extraer 3 bloques de hielo", "target": 3},
            {"code": "beacon", "text": "Instalar la baliza", "target": 1},
        ],
        "failConditions": ["Energía en 0 (la sombra no recarga paneles)", "Se acaba el tiempo", "Casco en 0"],
        "shipRequirements": {"minFuel": 80, "minCargo": 20, "minHull": 60, "requiredParts": ["engine", "landing_legs", "cargo_bay", "drill", "battery"]},
        "events": [
            {"id": "micrometeorites", "text": "Lluvia de micrometeoritos. Protege el casco.", "chance": 0.2, "duration": 8, "effect": "hull_damage_per_sec=2", "counterPart": "shield"},
            {"id": "solar_flare", "text": "Llamarada solar: los sistemas fallan unos segundos.", "chance": 0.1, "duration": 6, "effect": "controls_disabled; energy_drain_per_sec=5", "counterPart": "battery"},
            {"id": "crater_collapse", "text": "El borde del cráter se derrumba. ¡Despega!", "chance": 0.12, "duration": 5, "effect": "ground_unstable; hull_damage_per_sec=4", "counterPart": null},
        ],
    },
]

const HOWTO = """OBJETIVO
Elige una misión, construye una nave que cumpla sus requisitos y pilótala hasta completar los objetivos antes de que se acabe el tiempo.

CONTROLES EN VUELO
Flecha arriba o W: propulsor principal (gasta combustible)
Flecha izquierda/derecha o A/D: empuje lateral (en el aire)
E (mantener): extraer hielo e instalar la baliza (en la plataforma)
Esc: abortar la misión

REGLAS
- Para aterrizar, tu velocidad vertical y horizontal debe ser menor a 3 m/s.
- Vigila combustible, energía y casco. Si el casco llega a 0, la misión falla.
- Los eventos (micrometeoritos, llamaradas, derrumbes) pueden contrarrestarse con la pieza correcta (escudo, batería).
- En el cráter sombreado los paneles solares no recargan energía.
- Completar misiones da créditos (tu presupuesto para construir naves) y desbloquea piezas y misiones."""

const CREDITS = """MISSION CONTROL: SPACE SIMULATOR

Isaías: coordinación, backend y base de datos
Joaquín: diseño visual y menú
Andrew: selección de planeta y misión
Enrique: constructor de naves
Jorge: plataforma web
Adolfo: exploración y resultados

Hecho en 48 horas con Godot 4, Node.js, MySQL y Angular."""

const STORY = """EL ECO DE SHACKLETON

Año 2087. La Tierra se está quedando sin energía. Las agencias espaciales cerraron una por una, y solo queda un centro de control abandonado, con las luces a medias.

Tú eres el nuevo director de Mission Control. No tienes un gran presupuesto: tienes una nave reparada con piezas usadas, un puñado de créditos y una esperanza. El helio-3 de la Luna podría salvar al planeta.

La noche de tu primer turno, la consola despierta sola y muestra una línea que nadie escribió:

   "SEÑAL DETECTADA. ORIGEN: LUNA, CRÁTER SHACKLETON. REPITE CADA 11 MINUTOS."

Algo allá abajo está llamando. Y lleva millones de años esperando a que alguien conteste.

ACTO I: LA LUNA
Demuestra que tu nave puede llegar de una pieza, recolecta las muestras que vibran al ritmo de la señal y desciende al cráter donde el Sol nunca llega para instalar la baliza.

Al activarse, la señal deja de repetirse y traza coordenadas. Apuntan a Marte.

ACTO II: MARTE (próximamente)
Un relé construido por alguien que no era humano, medio sepultado bajo el polvo rojo, está despertando.

ACTO III: LOS ASTEROIDES (próximamente)
Entre las rocas hay una que no debería estar ahí. Dentro, algo duerme: el origen de la señal.

Cuando la compuerta se abre, la consola de Mission Control escribe sola una última línea:

   "BIENVENIDO. ERES EL PRIMERO QUE LLEGA A TIEMPO." """

class_name SkillRules
extends RefCounted

# Fase 17: cada personaje tiene dos habilidades propias que se apuntan con el ratón (o el stick derecho).
# Clic izquierdo = habilidad principal (golpe corto y frecuente); clic derecho = secundaria (más tiempo de recarga).
# El dash ya no golpea: solo sirve para moverse y esquivar (durante el dash no te dan las habilidades).

const KITS := {
	"mago": ["ember", "blink"],
	"trol": ["cleave", "roar"],
	"gnomo": ["wrench", "mine"],
	"nigro": ["skull", "pit"],
	# Fase 23: los 8 personajes nuevos (diseños de tools/arte/modular.py).
	"bruja": ["icicle", "blizzard"],
	"pirata": ["hook", "barrel"],
	"calabaza": ["crows", "pumpkin"],
	"rata": ["bite", "smoke"],
	"caballero": ["thrust", "charge"],
	"seta": ["spores", "shroom"],
	"vampiro": ["fang", "bats"],
	"diablo": ["trident", "firetrail"],
}

# Fase 21 (Miquel: "2 habilidades pero más claras"): algo más de espera entre usos, así hay menos cosas a la vez.
const COOLDOWNS := {
	"ember": 1.9, "blink": 7.0,
	"cleave": 1.4, "roar": 8.0,
	"wrench": 2.6, "mine": 6.5,
	"skull": 2.0, "pit": 8.5,
	"icicle": 1.8, "blizzard": 8.0,
	"hook": 4.2, "barrel": 6.5,
	"crows": 2.4, "pumpkin": 6.5,
	"bite": 3.2, "smoke": 9.0,
	"thrust": 1.5, "charge": 6.0,
	"spores": 2.8, "shroom": 12.0,
	"fang": 1.6, "bats": 7.0,
	"trident": 2.2, "firetrail": 8.5,
}

# Alcance máximo: distancia del proyectil o hasta dónde se puede colocar el efecto.
const RANGES := {
	"ember": 560.0, "blink": 210.0,
	"cleave": 92.0, "roar": 150.0,
	"wrench": 380.0, "mine": 260.0,
	"skull": 600.0, "pit": 320.0,
	"bomb": 340.0, "pin": 900.0,
	"icicle": 560.0, "blizzard": 300.0,
	"hook": 430.0, "barrel": 340.0,
	"crows": 380.0, "crow": 380.0, "pumpkin": 240.0,
	"bite": 170.0, "smoke": 0.0,
	"thrust": 118.0, "charge": 280.0,
	"spores": 320.0, "shroom": 200.0,
	"fang": 84.0, "bats": 260.0,
	"trident": 520.0, "firetrail": 0.0,
}

# Cuánto quita cada golpe: [fracción de los doblones, mínimo, máximo, aturdimiento en segundos].
const HITS := {
	"ember": [0.2, 1, 6, 0.35],
	"blink": [0.1, 1, 3, 0.2],
	"cleave": [0.25, 2, 7, 0.4],
	"wrench": [0.15, 1, 5, 0.25],
	"mine": [0.2, 1, 6, 0.5],
	"skull": [0.15, 1, 5, 0.2],
	"bomb": [0.25, 2, 8, 0.5],
	"icicle": [0.15, 1, 5, 0.2],
	"hook": [0.15, 1, 5, 0.3],
	"barrel": [0.25, 2, 8, 0.5],
	"crow": [0.1, 1, 3, 0.15],
	"pumpkin": [0.2, 1, 6, 0.4],
	"thrust": [0.2, 1, 6, 0.35],
	"charge": [0.25, 2, 7, 0.5],
	"spores": [0.1, 1, 4, 0.1],
	"fang": [0.15, 1, 5, 0.25],
	"trident": [0.15, 1, 5, 0.25],
	"fire": [0.1, 1, 3, 0.1],
}

# Proyectiles: velocidad (px/s) y radio de impacto.
# Fase 21: proyectiles más grandes y algo más lentos (se ven venir y se pueden esquivar) y que empujan.
const EMBER_SPEED := 540.0
const EMBER_RADIUS := 26.0
const EMBER_PUSH := 100.0
const SKULL_SPEED := 400.0
const SKULL_RADIUS := 28.0
const SKULL_PUSH := 70.0
const SKULL_TURN := 1.6          # radianes por segundo que gira hacia el rival más cercano
const SKULL_SEEK_RADIUS := 170.0
const SKULL_SLOW := 0.5          # multiplica la velocidad del que recibe
const SKULL_SLOW_SECONDS := 1.5
const WRENCH_SPEED := 480.0
const WRENCH_RETURN_SPEED := 560.0
const WRENCH_RADIUS := 30.0
const WRENCH_PUSH := 80.0
const WRENCH_COIN_RADIUS := 30.0
const SPAWN_OFFSET := 26.0

# Golpe del trol: cono delante del muñeco.
const CLEAVE_HALF_ANGLE := deg_to_rad(58.0)
const CLEAVE_PUSH := 130.0
const ROAR_PUSH := 160.0
const ROAR_SLOW := 0.6
const ROAR_SLOW_SECONDS := 1.2
const ROAR_STUN := 0.15

# Salto de llama del mago: aparece donde apuntas y suelta una llamarada al llegar.
const BLINK_BURST_RADIUS := 70.0
const BLINK_INVULN := 0.25

# Mina de muelle del gnomo.
const MINE_ARM_SECONDS := 0.6
const MINE_TRIGGER_RADIUS := 42.0
const MINE_BLAST_RADIUS := 84.0
const MINE_PUSH := 140.0
const MINE_LIFETIME := 14.0
const MINE_MAX := 2

# Fosa de almas del nigromante: avisa, y al abrirse atrapa y roba directamente.
const PIT_WARN_SECONDS := 0.6
const PIT_RADIUS := 92.0
const PIT_ROOT_SECONDS := 1.0
const PIT_STEAL := 2
const PIT_LINGER_SECONDS := 0.5

# Hechizos nuevos de cofre.
const BOMB_FLIGHT_SECONDS := 0.65
const BOMB_RADIUS := 110.0
const BOMB_PUSH := 150.0
const GOLD_RAIN_COINS := 5
const GOLD_RAIN_MIN := 70.0
const GOLD_RAIN_MAX := 120.0

# Fase 23: proyectiles de todos (velocidad, radio de impacto, empujón y si atraviesan a varios).
const SHOTS := {
	"ember": {"speed": EMBER_SPEED, "radius": EMBER_RADIUS, "push": EMBER_PUSH},
	"skull": {"speed": SKULL_SPEED, "radius": SKULL_RADIUS, "push": SKULL_PUSH},
	"wrench": {"speed": WRENCH_SPEED, "radius": WRENCH_RADIUS, "push": WRENCH_PUSH, "pierce": true},
	"icicle": {"speed": 640.0, "radius": 22.0, "push": 40.0},
	"hook": {"speed": 720.0, "radius": 24.0, "push": 0.0},
	"crow": {"speed": 500.0, "radius": 18.0, "push": 50.0},
	"trident": {"speed": 620.0, "radius": 24.0, "push": 70.0, "pierce": true},
}

# Escarcha (bruja del hielo).
const ICICLE_SLOW := 0.35
const ICICLE_SLOW_SECONDS := 1.0
const BLIZZARD_RADIUS := 115.0
const BLIZZARD_SECONDS := 3.0
const BLIZZARD_SLOW := 0.45
# Garfio (pirata): el gancho trae al rival hasta esta distancia de ti.
const HOOK_KEEP := 64.0
const HOOK_PULL_MAX := 300.0
const BARREL_FLIGHT_SECONDS := 0.7
const BARREL_RADIUS := 105.0
const BARREL_PUSH := 160.0
# Calabazo (espantapájaros).
const CROWS_COUNT := 3
const CROWS_SPREAD := deg_to_rad(13.0)
const PUMPKIN_ARM_SECONDS := 0.5
const PUMPKIN_TRIGGER_RADIUS := 44.0
const PUMPKIN_BLAST_RADIUS := 92.0
const PUMPKIN_PUSH := 120.0
const PUMPKIN_SLOW := 0.6
const PUMPKIN_SLOW_SECONDS := 1.2
const PUMPKIN_LIFETIME := 14.0
const PUMPKIN_MAX := 2
# Ratero (rata ladrona).
const BITE_RADIUS := 64.0
const BITE_STEAL := 2
const BITE_PUSH := 60.0
const SMOKE_RADIUS := 105.0
const SMOKE_SECONDS := 2.5
const SMOKE_INVISIBLE_SECONDS := 2.0
const SMOKE_SLOW := 0.6
# Herrumbre (caballero).
const THRUST_HALF_WIDTH := 34.0
const THRUST_PUSH := 200.0
const CHARGE_SECONDS := 0.34      # dura como un dash largo (va a la velocidad del dash)
const CHARGE_PUSH := 180.0
const CHARGE_STUN := 0.5
const CHARGE_CONTACT := 40.0
# Moho (chamana de las setas).
const SPORES_RADIUS := 82.0
const SPORES_SECONDS := 2.6
const SPORES_SLOW := 0.7
const SHROOM_SECONDS := 9.0
const SHROOM_PICK_RADIUS := 34.0
# Conde Hilo (vampiro).
const FANG_HALF_ANGLE := deg_to_rad(42.0)
const FANG_PUSH := 70.0
const BATS_INVULN := 0.7
# Tizón (diablillo).
const FIRETRAIL_SECONDS := 2.0
const FIRETRAIL_SPEED := 1.45     # corre más mientras deja el rastro
const FIRE_SPACING := 34.0
const FIRE_RADIUS := 30.0
const FIRE_SECONDS := 2.2

# Tiempo que el muñeco mantiene la pose de lanzar (solo para dibujarlo).
const CAST_POSE_SECONDS := 0.22

static func kit(character: String) -> Array:
	return KITS.get(character, KITS["mago"])

static func skill_for(character: String, slot: int) -> String:
	var skills := kit(character)
	return str(skills[clampi(slot, 0, skills.size() - 1)])

static func cooldown(skill: String) -> float:
	return float(COOLDOWNS.get(skill, 2.0))

static func range_of(skill: String) -> float:
	return float(RANGES.get(skill, 300.0))

# Las que se colocan en un punto (el resto se lanzan en una dirección).
static func targets_point(skill: String) -> bool:
	return skill in ["blink", "mine", "pit", "bomb", "blizzard", "barrel", "pumpkin", "spores", "shroom", "bats", "bite"]

## Fase 23: las que salen de ti (sin apuntar): la nube de humo y el rastro de fuego.
static func self_cast(skill: String) -> bool:
	return skill in ["smoke", "firetrail", "roar"]

static func shot_spec(kind: String) -> Dictionary:
	return SHOTS.get(kind, SHOTS["ember"])

static func cooldown_key(slot: int) -> String:
	return "s1_cd" if slot == 0 else "s2_cd"

static func can_cast(player: Dictionary, slot: int) -> bool:
	if bool(player.get("ghost", false)) or bool(player.get("disconnected", false)): return false
	if float(player.get(cooldown_key(slot), 0.0)) > 0.0: return false
	if float(player.get("stun", 0.0)) > 0.0 or float(player.get("rooted_left", 0.0)) > 0.0: return false
	if float(player.get("frozen_left", 0.0)) > 0.0 or float(player.get("recoil_left", 0.0)) > 0.0: return false
	return not SpellRules.is_active(player, "sheep")

# Punto al que apunta el jugador, recortado al alcance de la habilidad.
static func clamp_target(origin: Vector2, aim: Vector2, skill: String) -> Vector2:
	var offset := aim - origin
	var limit := range_of(skill)
	if offset.length() > limit: offset = offset.normalized() * limit
	return origin + offset

static func direction(origin: Vector2, aim: Vector2, fallback: Vector2) -> Vector2:
	var offset := aim - origin
	if offset.length_squared() < 4.0: return fallback.normalized() if fallback.length_squared() > 0.001 else Vector2.RIGHT
	return offset.normalized()

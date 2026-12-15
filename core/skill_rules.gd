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
}

# Fase 21 (Miquel: "2 habilidades pero más claras"): algo más de espera entre usos, así hay menos cosas a la vez.
const COOLDOWNS := {
	"ember": 1.9, "blink": 7.0,
	"cleave": 1.4, "roar": 8.0,
	"wrench": 2.6, "mine": 6.5,
	"skull": 2.0, "pit": 8.5,
}

# Alcance máximo: distancia del proyectil o hasta dónde se puede colocar el efecto.
const RANGES := {
	"ember": 560.0, "blink": 210.0,
	"cleave": 92.0, "roar": 150.0,
	"wrench": 380.0, "mine": 260.0,
	"skull": 600.0, "pit": 320.0,
	"bomb": 340.0, "pin": 900.0,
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
	return skill in ["blink", "mine", "pit", "bomb"]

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

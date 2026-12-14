class_name MoveRules
extends RefCounted

## Fase 20: arrancar y frenar no son instantáneos. La velocidad llega a la deseada en unas centésimas, así el
## muñeco tiene un poco de peso y los giros salen redondos en vez de en ángulo recto. Lo usan la simulación
## (personas y bots) y la predicción del cliente en red, para que los dos muevan igual.
static func accelerate(velocity: Vector2, wish: Vector2, delta: float) -> Vector2:
	var rate := GameConfig.PLAYER_SPEED / (GameConfig.PLAYER_ACCEL_SECONDS if wish.length() > 1.0 else GameConfig.PLAYER_DECEL_SECONDS)
	return velocity.move_toward(wish, rate * delta)

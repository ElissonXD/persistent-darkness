class_name PlayerHitbox
extends MeleeHitbox

# Hitbox do player. Igual à MeleeHitbox (as AttackPhase ligam e desligam do mesmo jeito), mas
# entrega o dano no formato do boss: take_damage(amount, stagger, element, buildup).
# Acerta o boss de dois jeitos (o mesmo alvo só leva um golpe por ativação, ver hit_targets):
#   - pelo corpo dele (CharacterBody2D na camada 3): funciona mesmo sem hurtbox na cena do boss
#   - por uma Area2D chamada Hurtbox, se o boss tiver uma
# As outras áreas do boss (MeleeHitbox, AreaWave, ThrownSword) NÃO recebem dano.
# Os dois sinais (area_entered e body_entered) são ligados na aba Sinais do player.tscn.

# Mapa do efeito da arma (PlayerStats.ON_HIT_EFFECTS) para o elemento que o boss entende
const ELEMENT_BY_EFFECT : Dictionary = {
	&"BURN_BUILDUP": "fire",
	&"PARALYSIS_BUILDUP": "eletric",
	&"FROSTBITE_BUILDUP": "freeze",
}

# Stagger do golpe atual (desconta da postura do boss). O player define ao começar cada golpe
var stagger : float = 0.0
# Buildup de cada efeito da arma no golpe atual: {&"BURN_BUILDUP": 10.0, ...}
var buildups : Dictionary = {}

func _on_area_entered(area: Area2D) -> void:
	if area.name == &"Hurtbox":
		deal_hit(area.owner)

# Corpo de inimigo (camada 3). O próprio player é ignorado (a cena de teste põe o corpo dele nessa camada)
func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		deal_hit(body)

func deal_hit(target: Node) -> void:
	if not active or target == null or target in hit_targets or not target.has_method("take_damage"):
		return

	hit_targets.append(target)
	target.take_damage(damage, stagger, "", 0.0)
	# cada efeito vai numa chamada própria só com buildup (dano 0), senão o dano se repetiria
	for effect in buildups:
		target.take_damage(0, 0.0, ELEMENT_BY_EFFECT[effect], buildups[effect])

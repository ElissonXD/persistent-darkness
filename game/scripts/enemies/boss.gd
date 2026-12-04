extends CharacterBody2D

@export_category('Boss Data')
@export var HEALTH : float = 1000
## Postura máxima: o stagger de cada golpe recebido desconta daqui; ao zerar o boss vai para o Stunned
## e a postura volta ao máximo. TODO: valor provisório, conferir no Notion
@export var POSTURE : float = 100.0
@export var BUILDUP_VALUE : float = 100.0
@export var WALK_SPEED : float = 300.0
@export var JUMP_VELOCITY : float = -400.0
## Marque se o desenho do spritesheet olha para a direita (os sheets do boss olham para a esquerda)
@export var SPRITE_FACES_RIGHT : bool = false

@export_category('Ataques')
# Cada item é o nome de um evento do StateChart que leva a um golpe (ex.: go_combo_a).
# Ao entrar no Attack1/Attack2 o boss sorteia um evento da lista da faixa de distância do player;
# se a lista da faixa estiver vazia, usa a faixa mais próxima que tiver golpe.
## Golpes do Attack1 com o player longe (>= LONG_DISTANCE)
@export var LONG_ATTACKS_1 : Array[String]
## Golpes do Attack1 com o player a média distância (>= MEDIUM_DISTANCE)
@export var MEDIUM_ATTACKS_1 : Array[String]
## Golpes do Attack1 com o player perto (< MEDIUM_DISTANCE)
@export var CLOSE_ATTACKS_1 : Array[String]
## Golpes do Attack2 com o player longe (>= LONG_DISTANCE)
@export var LONG_ATTACKS_2 : Array[String]
## Golpes do Attack2 com o player a média distância (>= MEDIUM_DISTANCE)
@export var MEDIUM_ATTACKS_2 : Array[String]
## Golpes do Attack2 com o player perto (< MEDIUM_DISTANCE)
@export var CLOSE_ATTACKS_2 : Array[String]
## Golpes exclusivos da fase 2 (ex.: go_to_sword_spawn). Sorteados junto com o Attack1 quando o
## Walk acaba o tempo sem alcançar o player; na fase 1 não entram no sorteio
@export var EXCLUSIVE_ATTACKS : Array[String]

@export_category('IA')
## Tempo parado no início da luta antes de começar a andar
@export var IDLE_DURATION : float = 1.0
## A partir desta distância horizontal o player está longe (golpes longos; descanso após o Attack2)
@export var LONG_DISTANCE : float = 500.0
## A partir desta distância horizontal o player está a média distância; abaixo dela, perto
@export var MEDIUM_DISTANCE : float = 300.0
## Duração do descanso
@export var REST_DURATION : float = 2.0
## Tempo caído (Stunned/Down), entre a queda e o levantar
@export var STUN_DURATION : float = 3.0
## Duração da queda ao quebrar a postura (Stunned/Stagger). TODO: valor provisório, conferir no Notion
@export var STUN_STAGGER_DURATION : float = 0.5
## Duração do levantar antes de voltar a andar (Stunned/GetUp). Igual à animação stun_getup (5 quadros a 8 fps)
@export var STUN_GETUP_DURATION : float = 0.625


@export_category('Walk')
@export var WALK_MAX_DURATION : float = 3.0
var walk_timer : float = 0

# TODO: ajustar todos os valores dos combos (provisórios, o grupo ainda não definiu)
@export_category('Combo A')
## Aviso antes do primeiro golpe (sem dano)
@export var COMBO_A_TELEGRAPHY : float = 0.6
## Duração de cada golpe (Hit1 e Hit2) com a hitbox ativa
@export var COMBO_A_HIT : float = 0.15
## Pausa sem dano entre Hit1 e Hit2
@export var COMBO_A_GAP : float = 0.35
## Janela de contra-ataque depois do Hit2
@export var COMBO_A_RECOVERY : float = 0.5
@export var COMBO_A_DAMAGE : int = 30
@export var COMBO_A_KNOCKBACK : Vector2 = Vector2(250, -150)

## Uppercut
@export_category('Uppercut')
@export var UPPERCUT_TELEGRAPHY : float = 0.5
@export var UPPERCUT_HIT : float = 0.5
@export var UPPERCUT_RECOVERY : float = 0.5
@export var UPPERCUT_DAMAGE : int = 40
@export var UPPERCUT_KNOCKBACK : Vector2 = Vector2(250, -500)
@export var UPPERCUT_STEP_VELOCITY : float = 500
var uppercut_direction : int

## Power wave
var power_wave = preload("res://game/scenes/projectiles/power_wave.tscn") 
@export_category('Power Wave')
@export var POWER_WAVE_TELEGRAPHY : float = 0.3
@export var POWER_WAVE_HIT : float = 0.5
@export var POWER_WAVE_GAP : float = 1.5
@export var POWER_WAVE_RECOVERY : float = 0.5
@export var POWER_WAVE_DAMAGE : int = 10
@export var POWER_WAVE_KNOCKBACK : Vector2 = Vector2(250, -150)

@export_category('Combo B')
## Aviso mais curto: o Combo B é continuação do Combo A
@export var COMBO_B_TELEGRAPHY : float = 0.3
@export var COMBO_B_HIT : float = 0.15
@export var COMBO_B_GAP : float = 0.35
@export var COMBO_B_RECOVERY : float = 0.5
@export var COMBO_B_DAMAGE : int = 30
@export var COMBO_B_KNOCKBACK : Vector2 = Vector2(250, -150)

@export_category('Stinger')
@export var STINGER_SPEED : float = 200
@export var STINGER_TELEGRAPHY:float = 0.4
@export var STINGER_HIT:float = 1.0
@export var STINGER_RECOVERY : float = 0.4
@export var STINGER_DAMAGE : int = 40
@export var STINGER_KNOCKBACK : Vector2 = Vector2(1000, -150)
var stinger_distance : float
var stinger_direction : int
var stinger_stop : bool
var stinger_hit_timer : float

# TODO: ajustar valores da espada arremessada (durações e alcance "a definir" no Notion)
@export_category('Sword Throw')
## Aviso antes do arremesso (sem dano): o boss recua o braço
@export var SWORD_THROW_TELEGRAPHY : float = 0.7
## Tempo da ida, até o fim do alcance (hitbox ativa)
@export var SWORD_THROW_OUTWARD : float = 0.6
## Tempo da volta pelo mesmo caminho (hitbox ativa)
@export var SWORD_THROW_RETURN : float = 0.6
## Janela de contra-ataque depois de pegar a espada de volta
@export var SWORD_THROW_RECOVERY : float = 0.6
## Distância horizontal que a espada percorre na ida
@export var SWORD_THROW_RANGE : float = 900.0
## Distância horizontal da mão do boss até o centro dele, para o lado em que ele olha (a espada sai e volta daqui).
## Não usa o Marker2D: ele é o ponto de saída do Power Wave, no chão
@export var SWORD_THROW_HAND_X : float = 105.0
## Altura do arremesso em relação à origem do boss (positivo = para baixo); deve ficar no peito do player
@export var SWORD_THROW_HEIGHT : float = 110.0
## Dano por passagem (acerta até 2 vezes: ida e volta)
@export var SWORD_THROW_DAMAGE : int = 25
@export var SWORD_THROW_KNOCKBACK : Vector2 = Vector2(250, -150)
# ponto de onde a espada sai e para onde ela volta (fixado na ida)
var sword_throw_origin : Vector2

@export_category('Fase 2')
## Fração da vida máxima (HEALTH) em que o boss entra na fase 2 (0.5 = 50%)
@export_range(0.0, 1.0, 0.05) var PHASE_2_HEALTH_RATIO : float = 0.5

@export_category('Barra de Vida')
@export var HEALTH_BAR_TWEEN_DURATION : float = 0.25

# vida atual (começa em HEALTH)
@export var PHASE_2_SPEED_MULT : float = 2.0
var health : float
# vira true uma vez e não volta (enter_phase_2)
var phase_2 : bool = false

# TODO: valores provisórios do ataque em área (Notion: "a definir"); escolhidos para o player
# (MOVE_SPEED 300, rolagem de 240 px com 0.25 s de i-frames, 100 de vida) conseguir reagir
@export_category('Ataque em área')
## Aviso com a marca do raio no chão (sem dano). Mais longo que os outros golpes: dá tempo de sair
## andando do raio mesmo colado no boss (~1 s andando + tempo de reação)
@export var AREA_ATTACK_TELEGRAPHY : float = 1.4
## Tempo com a onda ativa. Menor que os i-frames da rolagem, então rolar na hora certa também esquiva
@export var AREA_ATTACK_HIT : float = 0.25
## Boss parado depois da onda: janela para o player contra-atacar
@export var AREA_ATTACK_RECOVERY : float = 1.2
## Alcance horizontal da onda para cada lado do boss (maior que MEDIUM_DISTANCE: pega quem está perto)
@export var AREA_ATTACK_RADIUS : float = 400.0
## Altura da onda a partir do pé do boss: acima disso (plataforma, pulo no ápice) não acerta
@export var AREA_ATTACK_HEIGHT : float = 120.0
## Tempo mínimo entre dois ataques em área (conta a partir do início do golpe)
@export var AREA_ATTACK_COOLDOWN : float = 12.0
## Dano: 3 acertos matam o player (menos que o Uppercut/Stinger, porque é bem avisado e cobre área)
@export var AREA_ATTACK_DAMAGE : int = 35
## Empurrão para longe do boss
@export var AREA_ATTACK_KNOCKBACK : Vector2 = Vector2(600, -250)
# tempo que falta para o ataque em área ficar pronto de novo
var area_attack_cooldown_left : float = 0.0

@export_category("Sword Spawn")
@export var SWORD_SPAWN_TELEGRAPHY : float = 0.3
@export var SWORD_SPAWN_HIT : float = 0.15
@export var SWORD_SPAWN_GAP : float = 0.35
@export var SWORD_SPAWN_RECOVERY : float = 0.5


@export_category('Effects buildups')
@export var MAX_FIRE_BUILDUP : float = 100
@export var MAX_FREEZE_BUILDUP : float = 80
@export var MAX_ELETRIC_BUILDUP : float = 70
var FIRE_BUILDUP = 0
var FREEZE_BUILDUP = 0
var ELETRIC_BUILDUP = 0
var effects = {'fire': false, 'freeze': false, 'eletric': false}
const effect_colors := {
	"fire": Color("#ff7b1c"),   
	"freeze": Color("#6ee2ff"),
	"eletric": Color("#fff370")
}

@export_category('Effects debuffs')
@export var FIRE_DAMAGE : float = 2
@export var FIRE_REDUCTION : float = 0.8
@export var FREEZE_DAMAGE_DEBUFF : float = 1.2
@export var ELETRIC_SPEED_DEBUFF : float = 0.8
var fire_timer = 0.5


# Nodes
@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var state_chart: StateChart = $StateChart
@onready var combo_a: CompoundState = $StateChart/Root/Machine/Attack1/ComboA
@onready var uppercut: CompoundState = $StateChart/Root/Machine/Attack1/Uppercut
@onready var combo_b: CompoundState = $StateChart/Root/Machine/Attack2/ComboB
@onready var power_wave_a: CompoundState = $StateChart/Root/Machine/Attack1/PowerWaveA
@onready var power_wave_b: CompoundState = $StateChart/Root/Machine/Attack2/PowerWaveB
@onready var stinger: CompoundState = $StateChart/Root/Machine/Attack2/Stinger
@onready var sword_throw: CompoundState = $StateChart/Root/Machine/Attack1/SwordThrow
@onready var thrown_sword: ThrownSword = $ThrownSword
@onready var area_attack: CompoundState = $StateChart/Root/Machine/AreaAttack
@onready var area_wave: AreaWave = $AreaWave
@onready var collision_shape_2d: CollisionShape2D = $CollisionShape2D
@onready var sword_spawn: CompoundState = $StateChart/Root/Machine/SwordSpawn
@onready var melee_hitbox: MeleeHitbox = $MeleeHitbox
@onready var marker_2d: Marker2D = $Marker2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var stunned: CompoundState = $StateChart/Root/Machine/Stunned
@onready var health_bar: ProgressBar = $HealthBar

# sinais

signal set_fire(fire: bool, reduction : float)
signal boss_death

var player : Node2D = null
var health_bar_tween: Tween
# postura atual (começa e recarrega em POSTURE)
var posture : float

func _ready() -> void:
	# pegar o player
	player = get_player()
	
	# exports usados nos delay_in_seconds/guards das transições
	state_chart.set_expression_property(&"idle_duration", IDLE_DURATION)
	state_chart.set_expression_property(&"rest_duration", REST_DURATION)
	state_chart.set_expression_property(&"stun_duration", STUN_DURATION)
	state_chart.set_expression_property(&"stun_stagger", STUN_STAGGER_DURATION)
	state_chart.set_expression_property(&"stun_getup", STUN_GETUP_DURATION)
	state_chart.set_expression_property(&"player_far", false)
	configure_combo(combo_a, "combo_a", COMBO_A_TELEGRAPHY, COMBO_A_HIT, COMBO_A_GAP, COMBO_A_RECOVERY, COMBO_A_DAMAGE, COMBO_A_KNOCKBACK)
	configure_combo(combo_b, "combo_b", COMBO_B_TELEGRAPHY, COMBO_B_HIT, COMBO_B_GAP, COMBO_B_RECOVERY, COMBO_B_DAMAGE, COMBO_B_KNOCKBACK)
	configure_combo(power_wave_a, "power_wave", POWER_WAVE_TELEGRAPHY, POWER_WAVE_HIT, POWER_WAVE_GAP, POWER_WAVE_RECOVERY, POWER_WAVE_DAMAGE, POWER_WAVE_KNOCKBACK)
	configure_combo(power_wave_b, "power_wave", POWER_WAVE_TELEGRAPHY, POWER_WAVE_HIT, POWER_WAVE_GAP, POWER_WAVE_RECOVERY, POWER_WAVE_DAMAGE, POWER_WAVE_KNOCKBACK)
	configure_combo(stinger, "stinger", STINGER_TELEGRAPHY, 0, 0, STINGER_RECOVERY, STINGER_DAMAGE, STINGER_KNOCKBACK)
	configure_combo(uppercut, "uppercut", UPPERCUT_TELEGRAPHY, UPPERCUT_HIT, 0, UPPERCUT_RECOVERY, UPPERCUT_DAMAGE, UPPERCUT_KNOCKBACK)
	configure_combo(sword_throw, "sword_throw", SWORD_THROW_TELEGRAPHY, 0, 0, SWORD_THROW_RECOVERY, SWORD_THROW_DAMAGE, SWORD_THROW_KNOCKBACK)
	configure_combo(sword_spawn, "sword_spawn", SWORD_SPAWN_TELEGRAPHY, SWORD_SPAWN_HIT, SWORD_SPAWN_GAP, SWORD_SPAWN_RECOVERY, 0, Vector2.ZERO)
	state_chart.set_expression_property(&"sword_throw_outward", SWORD_THROW_OUTWARD)
	state_chart.set_expression_property(&"sword_throw_return", SWORD_THROW_RETURN)

	# fase 2 e ataque em área
	health = HEALTH
	health_bar.max_value = HEALTH
	health_bar.value = health
	posture = POSTURE
	state_chart.set_expression_property(&"phase_2", false)
	state_chart.set_expression_property(&"area_attack_ready", false)
	configure_combo(area_attack, "area_attack", AREA_ATTACK_TELEGRAPHY, AREA_ATTACK_HIT, 0, AREA_ATTACK_RECOVERY, AREA_ATTACK_DAMAGE, AREA_ATTACK_KNOCKBACK)
	# a onda nasce no pé do boss (base da colisão)
	var body_shape := collision_shape_2d.shape as RectangleShape2D
	area_wave.position = Vector2(0, collision_shape_2d.position.y + body_shape.size.y / 2.0)
	area_wave.setup(AREA_ATTACK_RADIUS, AREA_ATTACK_HEIGHT)

func _physics_process(delta: float) -> void:
	area_attack_cooldown_left = maxf(area_attack_cooldown_left - delta, 0.0)

	if not is_on_floor():
		velocity += get_gravity() * delta

	move_and_slide()

# ---------------LÓGICA DE TRANSIÇÃO GERAL----------------
"""
Walk -> ataque1 -> ataque2 -> walk/rest
exçeções: Heal, Ataque giratório e ataque estacas no chão (usadas a qualquer momento quando está 50% da vida)
qualquer estado vai pra stun
ESTADOS COMPOSTOS - 1 para cada elemento, 1 para fase 2 
"""

# ---------------ESTADOS DE ENTRADA----------------

# state_entered de cada filho do Root, com o nome do estado como bind
func _on_state_entered(state_name: StringName) -> void:

	# SEMPRE ao ir para um estado, ficar olhando pro player (antes de escolher o golpe)
	face(player_distance())

	# só o Walk move o boss na horizontal
	if state_name != &"Walk":
		velocity.x = 0

	# --- CONDICIONAIS DE CADA ESTADO ---
	if state_name == &"Idle":
		animated_sprite_2d.play("idle")
	if state_name == &"Rest":
		animated_sprite_2d.play("rest")
	if state_name == &"Walk":
		walk_timer = WALK_MAX_DURATION
		animated_sprite_2d.play("walk")
	if state_name == &"Attack1" or state_name == &"Attack2":
		var attack := pick_attack(get_attack_state(state_name))
		if attack != "":
			state_chart.send_event(attack)
	if state_name == &"AreaAttack":
		area_attack_cooldown_left = AREA_ATTACK_COOLDOWN
	if state_name == &"Stunned":
		# postura quebrada: recarrega para a próxima vez
		posture = POSTURE

func on_power_waveA_enter() -> void:
	instatiate_power_wave(false)
	return

func on_power_waveB_enter() -> void:
	instatiate_power_wave(true)
	return

func on_stinger_hit_enter() -> void:
	stinger_distance = player_distance()
	stinger_direction = signf(stinger_distance)
	var mult := get_speed_mult()
	velocity.x = stinger_direction * STINGER_SPEED * mult
	stinger_hit_timer = STINGER_HIT / mult
	stinger_stop = false
	return

#------UPPERCUT-------
func on_uppercut_hit_enter() -> void:
	uppercut_direction = int(melee_hitbox.facing)
	velocity.x = 0
	return
# Ida: a espada sai da mão e vai em linha reta até o fim do alcance, para o lado em que o boss
# está olhando (definido ao entrar no Attack1)
func on_sword_throw_outward_enter() -> void:
	sword_throw_origin = global_position + Vector2(melee_hitbox.facing * SWORD_THROW_HAND_X, SWORD_THROW_HEIGHT)
	var end := sword_throw_origin + Vector2(melee_hitbox.facing * SWORD_THROW_RANGE, 0)
	thrown_sword.fly(sword_throw_origin, end, SWORD_THROW_OUTWARD / get_speed_mult())

# Volta: pelo mesmo caminho, do ponto onde a espada está até a mão do boss
func on_sword_throw_return_enter() -> void:
	thrown_sword.fly(thrown_sword.global_position, sword_throw_origin, SWORD_THROW_OUTWARD / get_speed_mult())


# state_entered de cada AttackPhase. Chamado depois do _on_state_entered do estado pai
# (o addon entra primeiro no pai)
func _on_attack_phase_entered() -> void:
	# O addon avalia o guard de uma transição atrasada quando ela é enfileirada (na entrada
	# da fase), não quando o delay termina. Por isso a distância é medida a cada fase: a
	# decisão Rest/Walk do fim do Combo B usa a distância do início do Recovery
	# (este sinal é emitido antes do addon avaliar as transições da fase).
	state_chart.set_expression_property(&"player_far", is_player_far())
	# guard da saída Attack2 -> AreaAttack (vem depois do Go Rest, então só vale com o player perto)
	state_chart.set_expression_property(&"area_attack_ready", is_area_attack_ready())

#====== SWORDSPAWN
func _on_swordspawn_telegraphy_state_entered() -> void:
	velocity = Vector2.ZERO
	return

func _on_swordspawn_hit1_state_entered() -> void:
	var area_spawn = get_tree().get_first_node_in_group('sword_area')
	if area_spawn:
		area_spawn.invoke_swords(false)
	return

func _on_swordspawn_hit2_state_entered() -> void:
	var area_spawn = get_tree().get_first_node_in_group('sword_area')
	if area_spawn:
		area_spawn.invoke_swords(true)
	return

func _on_fire_state_entered() -> void:
	effects['fire'] = true
	set_fire.emit(true, FIRE_REDUCTION)
	fire_timer = 0.0
	change_shader_color(effect_colors['fire'])
	
	# fazer um for para cada ataque que nerfa o dano e ativa o efeito de
	return

func _on_freeze_state_entered() -> void:
	effects['freeze'] = true
	change_shader_color(effect_colors['freeze'])
	return

func _on_eletric_state_entered() -> void:
	effects['eletric'] = true
	change_shader_color(effect_colors['eletric'])
	apply_eletric_slow()
	return

func _on_normal_state_entered() -> void:
	for stat in effects:
		effects[stat] = false
	fire_timer = 0.0
	set_fire.emit(false, FIRE_REDUCTION)
	change_shader_color(Color.WHITE, 0.0)
	apply_eletric_slow()
	return

func _on_death_state_entered() -> void:
	state_chart.send_event('go_to_normal')
	velocity = Vector2.ZERO
	health_bar.hide()
	animation_player.play('RESET')
	animation_player.play("death")
	melee_hitbox.monitorable = false
	melee_hitbox.monitoring = false
	await animation_player.animation_finished
	boss_death.emit()
	queue_free()
	return


# ---------------ESTADOS DE PROCESSAMENTO ----------------

func _on_walk_state_physics_processing(_delta: float) -> void:
	var target := get_player()
	if target == null:
		velocity.x = 0
		return
	
	walk_timer -= _delta
	
	var distance_x := player_distance()
	face(distance_x)

	if absf(distance_x) < MEDIUM_DISTANCE:
		velocity.x = 0
		state_chart.send_event(&"go_attack_1")
		return
	
	if walk_timer <= 0:
		# fase 1: sempre Attack1. Fase 2: sorteia entre o Attack1 e um golpe exclusivo
		var attacks = [&'go_attack_1']
		if phase_2 and not EXCLUSIVE_ATTACKS.is_empty():
			attacks.append(EXCLUSIVE_ATTACKS.pick_random())
		state_chart.send_event(attacks.pick_random())
		velocity.x = 0
		return
	
	var walk_mult := ELETRIC_SPEED_DEBUFF if effects['eletric'] else 1.0
	velocity.x = signf(distance_x) * WALK_SPEED * walk_mult

func on_stinger_hit_physics_processing(_delta:float) -> void:
	var speed := STINGER_SPEED * get_speed_mult()
	velocity.x = move_toward(velocity.x, stinger_direction * stinger_distance, stinger_direction * speed * _delta)
	
	melee_hitbox.set_facing(stinger_direction)
	
	stinger_hit_timer -= _delta
	
	if stinger_hit_timer <= 0:
		stinger_stop = true
	
	if stinger_stop:
		state_chart.send_event(&'go_stinger_recovery')
		return
	
	return

# -------UPPERCUT---------

func on_uppercut_physics_processing(_delta: float) -> void:
	var step_vel := UPPERCUT_STEP_VELOCITY * get_speed_mult()
	velocity.x = move_toward(velocity.x, uppercut_direction * step_vel, step_vel * _delta)
	melee_hitbox.set_facing(uppercut_direction)
	return
# Recovery é uma AttackPhase igual às outras: o que muda de um golpe para outro é só a animação
# e a transição de saída (com delay), configuradas na cena:
#   Attack1/<golpe>/Recovery -> Attack2
#   Attack2/<golpe>/Recovery -> Rest (guard player_far) ou Walk

# TODO: Stunned (Stagger -> Down -> GetUp) sempre volta para Walk pela transição do GetUp em boss.tscn. Para onde sair é decisão em aberto.

func _on_fire_state_processing(delta: float) -> void:
	fire_timer += delta
	if fire_timer >= 0.5:
		fire_timer = 0.0
		health = maxf(health - FIRE_DAMAGE, 0.0)
		_update_health_bar()
		if health <= 0.0:
			state_chart.send_event(&"go_death")
	FIRE_BUILDUP -= delta
	if FIRE_BUILDUP <= 0:
		state_chart.send_event('go_to_normal')
	return

func _on_freeze_state_processing(_delta: float) -> void:
	FREEZE_BUILDUP -= _delta
	if FREEZE_BUILDUP <= 0:
		state_chart.send_event('go_to_normal')
	return

func _on_eletric_state_processing(_delta: float) -> void:
	ELETRIC_BUILDUP -= _delta
	if ELETRIC_BUILDUP <= 0:
		state_chart.send_event('go_to_normal')
	return

func _on_normal_state_processing(_delta: float) -> void:
	if OS.is_debug_build():
		if Input.is_key_pressed(KEY_F):
			FIRE_BUILDUP = MAX_FIRE_BUILDUP
			state_chart.send_event("go_to_fire")
		elif Input.is_key_pressed(KEY_U):
			state_chart.send_event("go_to_eletric")
			ELETRIC_BUILDUP = MAX_ELETRIC_BUILDUP
		elif Input.is_key_pressed(KEY_Z):
			FREEZE_BUILDUP = MAX_FREEZE_BUILDUP
			state_chart.send_event("go_to_freeze")
		elif Input.is_key_pressed(KEY_P):
			state_chart.send_event(&"posture_broken")
		elif Input.is_key_pressed(KEY_H):
			state_chart.send_event(&"go_death")

# ---------------ESTADOS DE SAÍDA----------------

func on_stinger_hit_exit():
	velocity.x = 0
	return

# Ligado no state_exited do Return (o boss pegou a espada) e do SwordThrow (golpe interrompido,
# ex.: Stunned no meio da ida)
func on_sword_throw_exit() -> void:
	thrown_sword.stow()

# ---------------UTILS----------------

# Durações viram expression properties (<prefixo>_telegraphy, _hit, _gap, _recovery) usadas nos
# delay_in_seconds das transições; dano e knockback vão para as fases com hitbox ativa.
# HITBOX e SPRITE vazios nas fases são preenchidos com a MeleeHitbox e o AnimatedSprite2D do boss.
func configure_combo(combo: Node, prefix: String, telegraphy: float, hit: float, gap: float, recovery: float, damage: int, knockback: Vector2) -> void:
	state_chart.set_expression_property(prefix + "_telegraphy", telegraphy)
	state_chart.set_expression_property(prefix + "_hit", hit)
	state_chart.set_expression_property(prefix + "_gap", gap)
	state_chart.set_expression_property(prefix + "_recovery", recovery)
	for phase in find_attack_phases(combo):
		# fase sem HITBOX/SPRITE no Inspetor usa os do boss (sem isso a fase não liga a hitbox)
		if phase.HITBOX == null:
			phase.HITBOX = melee_hitbox
		if phase.SPRITE == null:
			phase.SPRITE = animated_sprite_2d
		if phase.HITBOX_ACTIVE:
			phase.DAMAGE = damage
			phase.KNOCKBACK = knockback
		self.connect('set_fire', phase.set_fire)

func find_attack_phases(node: Node) -> Array[AttackPhase]:
	var phases : Array[AttackPhase] = []
	for child in node.get_children():
		if child is AttackPhase:
			phases.append(child)
		phases.append_array(find_attack_phases(child))
	return phases

func get_player() -> Node2D:
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as Node2D
	return player

# Distância horizontal até o player COM sinal (negativa = player à esquerda). Para direção.
func player_distance() -> float:
	var target := get_player()
	if target: return (target.global_position.x - global_position.x)
	return 0.0

# Distância horizontal até o player SEM sinal. Para comparar com as faixas de distância.
func player_abs_distance() -> float:
	return absf(player_distance())

func is_player_far() -> bool:
	return player_abs_distance() >= LONG_DISTANCE

# Ataque em área: só na fase 2, com o cooldown zerado e o player perto (< MEDIUM_DISTANCE)
func is_area_attack_ready() -> bool:
	return phase_2 and area_attack_cooldown_left <= 0.0 and player_abs_distance() < MEDIUM_DISTANCE

# Dano recebido pelo boss. Ao chegar em PHASE_2_HEALTH_RATIO da vida, entra na fase 2
func take_damage(amount: int, stagger: float, element: String, buildup: float) -> void:
	if effects['freeze']: amount *= FREEZE_DAMAGE_DEBUFF
	match element:
		'freeze':
			FREEZE_BUILDUP += buildup
		'fire':
			FIRE_BUILDUP += buildup
		'eletric':
			ELETRIC_BUILDUP += buildup
	check_effect_triggers()
	health = maxf(health - amount, 0.0)
	if health <= HEALTH * PHASE_2_HEALTH_RATIO:
		enter_phase_2()
	_update_health_bar()
	if health <= 0.0:
		state_chart.send_event(&"go_death")	
	take_stagger(stagger)

func _update_health_bar() -> void:
	health_bar.max_value = HEALTH
	if health_bar_tween and health_bar_tween.is_running():
		health_bar_tween.kill()
	health_bar_tween = create_tween()
	health_bar_tween.tween_property(health_bar, "value", health, HEALTH_BAR_TWEEN_DURATION)
# Dispara o efeito quando o buildup chega ao máximo (só se o boss não estiver sob outro efeito).
# O buildup vira o cronômetro do efeito, igual às teclas de debug em _on_normal_state_processing
func check_effect_triggers() -> void:
	if effects.values().has(true):
		return
	if FIRE_BUILDUP >= MAX_FIRE_BUILDUP:
		FIRE_BUILDUP = MAX_FIRE_BUILDUP
		state_chart.send_event('go_to_fire')
	elif FREEZE_BUILDUP >= MAX_FREEZE_BUILDUP:
		FREEZE_BUILDUP = MAX_FREEZE_BUILDUP
		state_chart.send_event('go_to_freeze')
	elif ELETRIC_BUILDUP >= MAX_ELETRIC_BUILDUP:
		ELETRIC_BUILDUP = MAX_ELETRIC_BUILDUP
		state_chart.send_event('go_to_eletric')

# Desconta o stagger da postura. Ao zerar, quebra a postura (Machine -> Stunned).
# Caído (Stunned ativo) a postura não cai, senão o golpe seguinte reiniciaria o Stunned.
func take_stagger(stagger: float) -> void:
	if stagger <= 0 or stunned.active:
		return
	posture = maxf(posture - stagger, 0.0)
	if posture <= 0:
		state_chart.send_event(&"posture_broken")

# Libera os golpes da fase 2. Também chamado pelas cenas de teste para forçar a fase 2
func enter_phase_2() -> void:
	if phase_2:
		return
	phase_2 = true
	state_chart.set_expression_property(&"phase_2", true)
	apply_eletric_slow()

# Listas de golpes do estado de ataque: [longos, médios, curtos], nessa ordem
func get_attack_state(state_number : String) -> Array:
	if state_number == &"Attack1": return [LONG_ATTACKS_1,MEDIUM_ATTACKS_1,CLOSE_ATTACKS_1]
	else: return [LONG_ATTACKS_2, MEDIUM_ATTACKS_2, CLOSE_ATTACKS_2]

# Sorteia um evento de golpe pela faixa de distância do player. Se a lista da faixa estiver
# vazia, tenta as faixas mais próximas. Retorna "" se nenhuma lista tiver golpe.
func pick_attack(lists: Array) -> String:
	var distance := player_abs_distance()
	var order : Array[int]
	if distance >= LONG_DISTANCE:
		order = [0, 1, 2]
	elif distance >= MEDIUM_DISTANCE:
		order = [1, 2, 0]
	else:
		order = [2, 1, 0]
	for i in order:
		if not lists[i].is_empty():
			return lists[i].pick_random()
	push_warning("Boss: nenhum golpe configurado nas listas de ataque")
	return ""

# Espelha o sprite conforme o lado para onde o desenho original olha (SPRITE_FACES_RIGHT)
func face(direction_x: float) -> void:
	if direction_x != 0:
		animated_sprite_2d.flip_h = (direction_x < 0) == SPRITE_FACES_RIGHT
		melee_hitbox.set_facing(direction_x)
		marker_2d.position.x = abs(marker_2d.position.x) * sign(direction_x)

# Contrato de dano: hurtbox do player (Area2D, camada 2) cujo dono tem take_damage()
func deal_damage(hurtbox: Area2D, amount: int, knockback: Vector2) -> void:
	var target = hurtbox.owner
	if target != null and target.has_method("take_damage"):
		target.take_damage(amount, knockback)
		


func _on_gap_1_state_entered() -> void:
	pass # Replace with function body.

func instatiate_power_wave(isStronger:bool):
	var instance = power_wave.instantiate()
	if animated_sprite_2d.flip_h: instance.DIRECTION = 1
	else: instance.DIRECTION = -1
	instance.position = marker_2d.global_position
	instance.STRONGER_VARIANT = isStronger;
	get_tree().current_scene.add_child(instance)
	return

func get_speed_mult() -> float:
	var mult := PHASE_2_SPEED_MULT if phase_2 else 1.0
	if effects['eletric']:
		mult *= ELETRIC_SPEED_DEBUFF
	return mult

func update_combo_timings(mult: float) -> void:
	var combos = [
		["combo_a", COMBO_A_TELEGRAPHY, COMBO_A_HIT, COMBO_A_GAP, COMBO_A_RECOVERY],
		["combo_b", COMBO_B_TELEGRAPHY, COMBO_B_HIT, COMBO_B_GAP, COMBO_B_RECOVERY],
		["power_wave", POWER_WAVE_TELEGRAPHY, POWER_WAVE_HIT, POWER_WAVE_GAP, POWER_WAVE_RECOVERY],
		["stinger", STINGER_TELEGRAPHY, 0.0, 0.0, STINGER_RECOVERY],
		["uppercut", UPPERCUT_TELEGRAPHY, UPPERCUT_HIT, 0.0, UPPERCUT_RECOVERY],
		["sword_throw", SWORD_THROW_TELEGRAPHY, 0.0, 0.0, SWORD_THROW_RECOVERY],
		["sword_spawn", SWORD_SPAWN_TELEGRAPHY, SWORD_SPAWN_HIT, SWORD_SPAWN_GAP, SWORD_SPAWN_RECOVERY],
		["area_attack", AREA_ATTACK_TELEGRAPHY, AREA_ATTACK_HIT, 0.0, AREA_ATTACK_RECOVERY]
	]
	
	for c in combos:
		state_chart.set_expression_property(c[0] + "_telegraphy", c[1] / mult)
		state_chart.set_expression_property(c[0] + "_hit", c[2] / mult)
		state_chart.set_expression_property(c[0] + "_gap", c[3] / mult)
		state_chart.set_expression_property(c[0] + "_recovery", c[4] / mult)

func apply_eletric_slow() -> void:
	var mult := get_speed_mult()

	animated_sprite_2d.speed_scale = mult
	animation_player.speed_scale = mult
	
	state_chart.set_expression_property(&"idle_duration", IDLE_DURATION / mult)
	state_chart.set_expression_property(&"rest_duration", REST_DURATION / mult)
	state_chart.set_expression_property(&"stun_duration", STUN_DURATION / mult)
	state_chart.set_expression_property(&"stun_stagger", STUN_STAGGER_DURATION / mult)
	state_chart.set_expression_property(&"stun_getup", STUN_GETUP_DURATION / mult)
	state_chart.set_expression_property(&"sword_throw_outward", SWORD_THROW_OUTWARD / mult)
	state_chart.set_expression_property(&"sword_throw_return", SWORD_THROW_RETURN / mult)
	
	update_combo_timings(mult)


func change_shader_color(color: Color, mix_weight : float = 0.3) -> void:
	var mat := animated_sprite_2d.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("tint_color", color)
		mat.set_shader_parameter("mix_weight", mix_weight)

func _on_melee_hitbox_area_entered(area: Area2D) -> void:
	stinger_stop = true

# kkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkk

func _on_naoficaemcimadacabeca_area_entered(area: Area2D) -> void:
	var target = area.owner
	var direction = -1 if target.sprite.flip_h else 1
	var knockback = Vector2(900, -350)
	target.take_damage(5, Vector2(absf(knockback.x) * direction, knockback.y))

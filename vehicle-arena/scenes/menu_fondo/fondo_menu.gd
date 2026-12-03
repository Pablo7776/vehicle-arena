extends Node3D

## Fondo del menú: la misma arena donde se juega (terreno, árboles, pasto, luz)
## con una cámara que la sobrevuela despacio, girando alrededor del centro.
##
## Se arma a partir de main.tscn (la escena de la partida) sacándole todo lo que
## "juega": el jabalí, el game_manager (reloj, resultado, analytics), el ítem, etc.
## Así se ve exactamente igual que en la partida, sin mantener otra escena.
##
## Cuando empieza la partida se borra (si no, habría dos arenas superpuestas:
## el doble de física y de dibujado) y vuelve al volver al menú o a la sala.
## Bonus: mientras estás en el menú, el celular ya compila los shaders del mapa,
## así el arranque de la partida traba menos.

const ESCENA_PARTIDA := preload("res://scenes/main/main.tscn")

## Lo que se saca de main.tscn para el fondo (rutas dentro de la escena)
const SACAR: Array[String] = [
	"TargetDummy",
	"PrecalentarShaders",
	"NavigationRegion3D/Arena/game_manager",
	"NavigationRegion3D/Arena/Item_life",
	"NavigationRegion3D/Arena/CanvasLayer",
	"NavigationRegion3D/Arena/Label",
]

@export_group("Cámara")
## Punto al que mira la cámara (más o menos el centro de la arena)
@export var centro := Vector3(0, -10, 0)
## Distancia al centro y altura de la cámara, en metros
@export var radio := 180.0
@export var altura := 55.0
## Grados por segundo que gira (más chico = más lento)
@export var velocidad_grados := 4.0

var _escena: Node3D = null
var _camara := Camera3D.new()
var _angulo := 0.0


func _ready() -> void:
	_camara.far = 2000.0
	add_child(_camara)
	NetworkManager.partida_iniciada.connect(_quitar_arena)
	NetworkManager.entraste_a_sala.connect(_poner_arena)
	NetworkManager.saliste_de_sala.connect(_poner_arena)
	_poner_arena()


func _poner_arena() -> void:
	if _escena != null:
		return
	_escena = ESCENA_PARTIDA.instantiate()
	# Sacamos lo que "juega" ANTES de agregarla al árbol: así su código nunca corre
	for ruta in SACAR:
		var nodo := _escena.get_node_or_null(ruta)
		if nodo != null:
			nodo.get_parent().remove_child(nodo)
			nodo.free()
	add_child(_escena)
	_camara.current = true
	_mover_camara()


func _quitar_arena() -> void:
	if _escena != null:
		_escena.queue_free()
		_escena = null


func _process(delta: float) -> void:
	if _escena == null:
		return
	_angulo += deg_to_rad(velocidad_grados) * delta
	_mover_camara()


func _mover_camara() -> void:
	var pos := centro + Vector3(cos(_angulo) * radio, altura, sin(_angulo) * radio)
	_camara.look_at_from_position(pos, centro, Vector3.UP)

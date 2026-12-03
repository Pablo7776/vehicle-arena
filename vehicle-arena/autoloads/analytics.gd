extends Node

## Analytics con Talo (trytalo.com). Va como autoload con el nombre "Analytics".
##
## Qué mide:
##   - Evento "game_opened": cada vez que se abre el juego (con la plataforma).
##   - Estadística STAT_PARTIDAS: +1 cada vez que empieza una partida.
##   - Estadística STAT_CAZADOS: +1 cuando ESTE jugador caza al jabalí.
##   - Estadística STAT_PERDIDAS: +1 cuando no lo caza (lo cazó otro o se escapó).
##   - Evento "partida_terminada": cómo terminó y cuánto duró.
## Las llama game_manager.gd. Para sumar más, desde cualquier script:
##     Analytics.evento("nombre", {"dato": "valor"})
##
## Cada jugador manda sus propios datos desde su máquina: no pasa por GD-Sync.

## Archivo donde guardamos un identificador propio si el sistema no da uno
## (por ejemplo en la versión Web)
const ARCHIVO_ID := "user://analytics_id.txt"

## Nombres INTERNOS de las estadísticas en Talo (columna "Internal name" en Stats).
## Si en Talo les pusiste otro nombre interno, cambialo acá.
const STAT_PARTIDAS := "game_start"  # "juegos comenzados"
const STAT_CAZADOS := "game_won"     # "jabali capturado"
const STAT_PERDIDAS := "game_lost"   # "juegos perdidos"

var _listo := false   # true cuando Talo ya sabe quién es este jugador
# Lo que se pidió mandar ANTES de que Talo identificara al jugador (por ejemplo,
# si empezás una partida enseguida de abrir el juego). Se manda apenas esté listo.
var _pendientes: Array[Callable] = []


func _ready() -> void:
	# Talo necesita saber QUIÉN manda los datos antes de aceptar eventos.
	# Usamos un jugador anónimo con un identificador de este dispositivo.
	await Talo.players.identify("anonymous", _id_del_dispositivo())
	_listo = true
	evento("game_opened", {"plataforma": OS.get_name()})
	for pendiente in _pendientes:
		pendiente.call()
	_pendientes.clear()


## Manda un evento a Talo. `datos` son detalles opcionales (todo como texto).
func evento(nombre: String, datos: Dictionary = {}) -> void:
	if not _listo:
		_pendientes.append(evento.bind(nombre, datos))   # se manda cuando esté listo
		return
	# Talo pide un diccionario tipado: claves y valores de texto
	var props: Dictionary[String, String] = {}
	for clave in datos:
		props[str(clave)] = str(datos[clave])
	Talo.events.track(nombre, props)


## Lo llama game_manager.gd cuando empieza una partida.
func partida_empezada() -> void:
	_sumar_stat(STAT_PARTIDAS)
	evento("partida_empezada", {"jugadores": NetworkManager.jugadores_en_sala().size()})


## Lo llama game_manager.gd cuando termina una partida.
## `resultado`: "cazaste", "cazo_otro" o "escapo". `duracion`: segundos jugados.
func partida_terminada(resultado: String, duracion: float) -> void:
	if resultado == "cazaste":
		_sumar_stat(STAT_CAZADOS)
	else:
		_sumar_stat(STAT_PERDIDAS)
	evento("partida_terminada", {
		"resultado": resultado,
		"duracion": int(round(duracion)),
	})


# Suma 1 a una estadística de Talo
func _sumar_stat(nombre: String) -> void:
	if not _listo:
		_pendientes.append(_sumar_stat.bind(nombre))   # se manda cuando esté listo
		return
	Talo.stats.track(nombre)


# Un identificador que no cambia entre partidas para el mismo dispositivo
func _id_del_dispositivo() -> String:
	var id := OS.get_unique_id()
	if id != "":
		return id
	# En algunas plataformas (Web) no hay: inventamos uno y lo guardamos
	if FileAccess.file_exists(ARCHIVO_ID):
		return FileAccess.get_file_as_string(ARCHIVO_ID).strip_edges()
	id = "%d_%d" % [Time.get_unix_time_from_system(), randi()]
	var archivo := FileAccess.open(ARCHIVO_ID, FileAccess.WRITE)
	if archivo != null:
		archivo.store_string(id)
	return id

extends Node

## Anuncios con AdMob (plugin "AdMob" de Poing Studios, el que vimos en clase).
## Va como autoload con el nombre "Anuncios".
##
## Modelo: el juego es gratis y los anuncios ayudan a pagar el servidor
## multijugador (GD-Sync). Para no cansar al jugador:
##   - Solo anuncios INTERSTICIALES (pantalla completa) al volver a la sala,
##     nunca durante una partida.
##   - Nunca después de la primera partida; después, uno cada `cada_cuantas_partidas`.
## NetworkManager llama a al_volver_a_sala() cada vez que termina una ronda.

## ID de unidad de anuncio intersticial. ESTE ES EL DE PRUEBA DE GOOGLE:
## usalo siempre mientras desarrollás (si tocás anuncios reales de tu propio
## juego, Google puede suspender tu cuenta). Para publicar, poné el tuyo de AdMob.
const ID_INTERSTICIAL := "ca-app-pub-3940256099942544/1033173712"

## Cada cuántas partidas terminadas se muestra un anuncio (2 = en la 2.ª, 4.ª, 6.ª...)
@export var cada_cuantas_partidas := 2

var _activo := false              # solo en Android (y en el editor, con anuncios de prueba)
var _intersticial: InterstitialAd = null
var _callback_pantalla := FullScreenContentCallback.new()
var _partidas_terminadas := 0


func _ready() -> void:
	_activo = OS.has_feature("android") or OS.has_feature("editor")
	if not _activo:
		return   # PC exportada / Web: sin anuncios

	# Cuando el jugador cierra el anuncio, cargamos el siguiente para tenerlo listo
	_callback_pantalla.on_ad_dismissed_full_screen_content = func() -> void:
		_cargar_intersticial()
	_callback_pantalla.on_ad_failed_to_show_full_screen_content = func(_error: AdError) -> void:
		_cargar_intersticial()

	# Igual que en clase: inicializar una sola vez, al abrir el juego
	var listener := OnInitializationCompleteListener.new()
	listener.on_initialization_complete = func(_estado) -> void:
		_cargar_intersticial()
	MobileAds.initialize(listener)


## Lo llama NetworkManager cada vez que todos vuelven a la sala después de una partida.
func al_volver_a_sala() -> void:
	if not _activo:
		return
	_partidas_terminadas += 1
	if _partidas_terminadas % cada_cuantas_partidas != 0:
		return   # todavía no toca (y nunca después de la primera)
	if _intersticial == null:
		return   # no se llegó a cargar (sin internet, etc.): esta vez no hay anuncio
	_intersticial.show()


## Para probar: muestra el intersticial ya mismo, sin esperar partidas.
## (Lo usa el botón "Probar anuncio" del menú, que solo existe en versiones de prueba.)
func mostrar_ahora() -> void:
	if not _activo:
		print("Anuncios: solo funcionan en Android o en el editor")
		return
	if _intersticial == null:
		print("Anuncios: todavía no hay un anuncio cargado (esperá unos segundos)")
		return
	_intersticial.show()


func _cargar_intersticial() -> void:
	if _intersticial != null:
		_intersticial.destroy()   # liberar el anterior antes de pedir otro
		_intersticial = null
	var al_cargar := InterstitialAdLoadCallback.new()
	al_cargar.on_ad_loaded = func(anuncio: InterstitialAd) -> void:
		_intersticial = anuncio
		_intersticial.full_screen_content_callback = _callback_pantalla
	al_cargar.on_ad_failed_to_load = func(error: LoadAdError) -> void:
		print("Anuncios: no se pudo cargar el intersticial: ", error.message)
	InterstitialAdLoader.new().load(ID_INTERSTICIAL, AdRequest.new(), al_cargar)

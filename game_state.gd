extends Node
## State global antar scene: pilihan karakter MC.

const MUSIC_STREAM := preload("res://asset/songs/simple.ogg")

enum McGender { MALE, FEMALE }

var selected_mc: McGender = McGender.MALE

# Posisi spawn MC berikutnya, di-set oleh map_connector sebelum pindah scene.
var next_spawn_position := Vector2.ZERO
var has_next_spawn := false

var _music_player: AudioStreamPlayer


func _ready() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "Backsound"
	_music_player.stream = MUSIC_STREAM
	if _music_player.stream is AudioStreamOggVorbis:
		(_music_player.stream as AudioStreamOggVorbis).loop = true
	add_child(_music_player)


func play_music() -> void:
	if _music_player.playing:
		return
	_music_player.play()

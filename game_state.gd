extends Node
## State global antar scene: pilihan karakter MC.

enum McGender { MALE, FEMALE }

var selected_mc: McGender = McGender.MALE

# Posisi spawn MC berikutnya, di-set oleh map_connector sebelum pindah scene.
var next_spawn_position := Vector2.ZERO
var has_next_spawn := false

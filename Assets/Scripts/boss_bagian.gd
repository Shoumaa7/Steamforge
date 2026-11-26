extends StaticBody2D
## Satu bagian tubuh boss (capit, turbin, pipa uap, lampu suar).
## Serangan Player (tombak / proyektil) memanggil terima_damage(); bagian ini hanya meneruskannya ke boss.

@export var nama: StringName = &""

var boss: Node = null

func terima_damage(damage: int = 1, _arah: float = 0.0) -> void:
	if boss and boss.has_method("bagian_kena"):
		boss.bagian_kena(self, damage)

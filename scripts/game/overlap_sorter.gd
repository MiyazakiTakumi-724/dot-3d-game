class_name OverlapSorter
extends Node
## すべての絵が refresh したあとに、そばにいる動くものどうしの描く順を直す（2026-11-30）。
## process_priority を大きくして、ほかのノードの _process のあとに動かす。

var field: Node

func _init(f: Node) -> void:
	field = f
	process_priority = 1000

func _process(_delta: float) -> void:
	StackSprite.order_overlaps(field.overlap_sprites())

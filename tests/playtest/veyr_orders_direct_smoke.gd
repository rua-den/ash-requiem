extends "res://tests/playtest/support/veyr_orders.gd"

func _run() -> void:
	await verify_orders(false)

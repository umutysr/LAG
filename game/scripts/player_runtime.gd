extends Node2D
signal health_changed(value: float, source_direction: Vector2)
func take_damage(amount: float, source_direction: Vector2 = Vector2.ZERO) -> void:
    var controller := get_parent()
    if controller.invulnerable > 0.0 or controller.game_over:
        controller._emit_passive_event("dodged")
        controller._emit_passive_event("dodge_reaction")
        controller._emit_passive_event("damage_reduced")
        return
    controller.hp -= amount
    controller.invulnerable = 1.0
    controller.hero_sprite.modulate = Color(1,0.37,0.4)
    var tw := create_tween()
    tw.tween_property(controller.hero_sprite,"modulate",Color.WHITE,0.22)
    health_changed.emit(controller.hp, source_direction)

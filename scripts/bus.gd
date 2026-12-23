extends Node
## Zentrale Signale. Systeme reden hierüber miteinander statt direkt.
signal toast(text: String, icon: String)
signal quest_event(kind: String, amount: int)
signal inventory_changed
signal block_changed(pos: Vector3i, old_id: int, new_id: int)
signal health_changed(value: int)
signal day_changed(is_night: bool)
signal unlocked(key: String)
signal power_changed
signal quest_changed
signal plot_loaded(key: Vector2i)
signal say(who: String, text: String, look: Dictionary)

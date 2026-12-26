extends "res://tests/playtest/azrakar_rules_smoke.gd"
## Opposite hand, no self-only detour. Start the protected walk at the genuine combat release point.
func first_escape()->bool: return false
func seed_value()->int: return 24
func report_name()->String: return "azrakar_first_cover_smoke"

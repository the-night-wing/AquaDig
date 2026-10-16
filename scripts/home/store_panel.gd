extends VBoxContainer
## Old Brine's Store: long upgrade tracks (shells + scrap), one-time gadgets,
## carried supplies (bombs, beacons, air), and a scrap dealer.

signal notices(lines: Array)
signal closed

const TABS := ["Upgrades", "Gadgets", "Supplies", "Scrap"]
const QUIPS := [
	"\"Your grandpa's drill was pointy. Pointy is for amateurs.\"",
	"\"I'm not saying it's held together by tape. I'm saying the tape is load-bearing.\"",
	"\"Bombs are for bedrock, kid. Not for fishing. Not for Nori's shed. Not again.\"",
	"\"Scrap's the real currency down here. Shells are just scrap that's shy.\"",
	"\"Eight kilometres deep? Nobody's been that far. Except my ex-wife's cooking.\"",
]

var tab := "Upgrades"
var _wallet: Label
var _content: VBoxContainer


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	_wallet = UiKit.label("", 18, UiKit.ACCENT)
	_wallet.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_wallet)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	add_child(tabs)
	for t: String in TABS:
		var name_t := t
		var b := UiKit.button(t, func() -> void:
			tab = name_t
			_refresh(), 44)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 15)
		b.set_meta("tab", t)
		tabs.add_child(b)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 470)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 12)
	scroll.add_child(_content)
	add_child(UiKit.label("Old Brine: " + QUIPS[Game.rng.randi_range(0, QUIPS.size() - 1)], 14, UiKit.MUTED, true))
	add_child(UiKit.secondary(UiKit.button("Close", func() -> void: closed.emit(), 46)))
	_refresh()


func _refresh() -> void:
	var p := Game.progress
	_wallet.text = "%d shells  ·  %d scrap" % [p.shells, p.scrap]
	for b: Node in get_child(1).get_children():
		(b as Button).modulate = Color(1, 1, 1) if b.get_meta("tab") == tab else Color(0.6, 0.6, 0.6)
	for c: Node in _content.get_children():
		c.queue_free()
	match tab:
		"Upgrades":
			for key: String in ["drill", "oxygen", "cargo", "hull"]:
				_upgrade_row(key)
		"Gadgets":
			for key: String in Progress.store().get("gadgets", {}):
				_gadget_row(key)
		"Supplies":
			for key: String in Progress.store().get("supplies", {}):
				_supply_row(key)
		"Scrap":
			_scrap_rows()


func _row(title: String, title_color: Color, desc: String, button_text: String, enabled: bool, action: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_content.add_child(row)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	v.add_child(UiKit.label(title, 18, title_color))
	v.add_child(UiKit.label(desc, 14, UiKit.MUTED, true))
	var b := UiKit.button(button_text, action, 52)
	b.custom_minimum_size.x = 112
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 15)
	b.disabled = not enabled
	row.add_child(b)


func _cost_text(shells: int, scrap: int) -> String:
	return "%d" % shells if scrap <= 0 else "%d\n+%d scrap" % [shells, scrap]


func _upgrade_row(key: String) -> void:
	var p := Game.progress
	var d := Progress.upgrade_def(key)
	var lvl: int = p.levels[key]
	var maxed := lvl >= p.max_level(key)
	var effect := "%s  ->  %s" % [_effect(key, lvl), _effect(key, lvl + 1)] if not maxed else _effect(key, lvl)
	_row("%s  Lv %d/%d" % [d.get("name", key), lvl, p.max_level(key)], UiKit.ACCENT,
		"%s\n%s" % [effect, d.get("desc", "")],
		"MAX" if maxed else _cost_text(p.upgrade_cost(key), p.upgrade_scrap(key)),
		p.can_buy_upgrade(key),
		func() -> void:
			if Game.progress.buy_upgrade(key):
				Sfx.play("buy")
				_after_purchase(Game.game_event("upgrade", {"key": key})))


func _effect(key: String, lvl: int) -> String:
	var probe := Progress.new()
	probe.levels[key] = lvl
	match key:
		"drill":
			return "speed x%.1f, cuts tier %d" % [probe.drill_speed(), lvl]
		"oxygen":
			return "%d s of air" % int(probe.oxygen_max())
		"cargo":
			return "%d slots" % probe.cargo_max()
		"hull":
			return "%d%% damage taken" % int(round(probe.damage_factor() * 100.0))
	return ""


func _gadget_row(key: String) -> void:
	var p := Game.progress
	var d := Progress.gadget_def(key)
	var owned: bool = p.gadgets.get(key, false)
	var affordable := p.shells >= int(d.cost) and p.scrap >= int(d.get("scrap", 0))
	_row(str(d.name) + ("  (owned)" if owned else ""), UiKit.GOOD if owned else UiKit.ACCENT, d.desc,
		"OWNED" if owned else _cost_text(int(d.cost), int(d.get("scrap", 0))),
		not owned and affordable,
		func() -> void:
			if Game.progress.buy_gadget(key):
				Sfx.play("buy")
				_after_purchase(Game.game_event("upgrade", {"key": key})))


func _supply_row(key: String) -> void:
	var p := Game.progress
	var d := Progress.supply_def(key)
	var have := int(p.items.get(key, 0))
	var full := have >= int(d.get("max", 1))
	var affordable := p.shells >= int(d.cost) and p.scrap >= int(d.get("scrap", 0))
	_row("%s  (%d/%d)" % [d.name, have, int(d.get("max", 1))], UiKit.ACCENT, d.desc,
		"FULL" if full else "+1  " + _cost_text(int(d.cost), int(d.get("scrap", 0))),
		not full and affordable,
		func() -> void:
			if Game.progress.buy_supply(key):
				Sfx.play("buy")
				_after_purchase([]))


func _scrap_rows() -> void:
	var p := Game.progress
	var price := int(Progress.store().get("scrap_price", 5))
	_content.add_child(UiKit.label("Old Brine buys scrap at %d shells apiece. Upgrades and supplies also eat scrap, so maybe keep some." % price, 15, UiKit.TEXT, true))
	for amount: int in [1, 10, 100000]:
		var n := amount
		var label := "Sell all" if amount > 1000 else "Sell %d" % amount
		var sells := mini(n, p.scrap)
		_row(label, UiKit.ACCENT, "%d scrap -> %d shells" % [sells, sells * price], label, sells > 0,
			func() -> void:
				if Game.progress.sell_scrap(n) > 0:
					Sfx.play("pickup")
					_after_purchase([]))


func _after_purchase(lines: Array) -> void:
	Game.save_game()
	Game.notify_changed()
	if not lines.is_empty():
		notices.emit(lines)
	_refresh()

extends Control

signal closed
signal equipment_changed
signal equipment_action_requested(action: String, value: String)
const DEFINITIONS_PATH := "res://resources/catalogs/equipment_definitions.json"
const HERO_TEXTURE := preload("res://assets/characters/player/hero_v3/hero_portrait.png")
var selected_instance := ""
var grid: GridContainer
var detail: VBoxContainer
var slot_labels: Dictionary = {}
var filter_category := ""
var panel_node: PanelContainer

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var veil := ColorRect.new()
    veil.color = Color(0.004, 0.009, 0.018, 0.94)
    veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(veil)
    panel_node=PanelContainer.new()
    panel_node.add_theme_stylebox_override("panel", _style(Color(0.018,0.027,0.044,0.99),Color(0.62,0.48,0.26,0.98),2))
    add_child(panel_node)
    resized.connect(_layout_panel)
    _layout_panel()
    var root := VBoxContainer.new()
    root.add_theme_constant_override("separation", 8)
    panel_node.add_child(root)
    var header := HBoxContainer.new(); root.add_child(header)
    var title := Label.new(); title.text="KARAKTER DEFTERİ  ·  ENVANTER"; title.size_flags_horizontal=Control.SIZE_EXPAND_FILL; title.add_theme_font_size_override("font_size",16); title.add_theme_color_override("font_color",Color(0.94,0.79,0.49)); header.add_child(title)
    var close := Button.new(); close.text="KAPAT"; close.custom_minimum_size=Vector2(72,34); close.pressed.connect(func(): closed.emit()); header.add_child(close)
    var currency := Label.new(); currency.text="SEV. 1    ALTIN %d    RUH %d" % [GameState.run_data.get("gold",0),GameState.run_data.get("souls",0)]; currency.add_theme_font_size_override("font_size",11); currency.add_theme_color_override("font_color",Color(0.72,0.75,0.72)); root.add_child(currency)
    var hero_row := HBoxContainer.new(); hero_row.custom_minimum_size.y=146; hero_row.add_theme_constant_override("separation",7); root.add_child(hero_row)
    var hero := TextureRect.new(); hero.texture=HERO_TEXTURE; hero.custom_minimum_size=Vector2(94,142); hero.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; hero.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; hero.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST; hero_row.add_child(hero)
    var slots := HFlowContainer.new(); slots.size_flags_horizontal=Control.SIZE_EXPAND_FILL; slots.add_theme_constant_override("h_separation",3); slots.add_theme_constant_override("v_separation",3); hero_row.add_child(slots)
    for slot in ["helmet","weapon","armor","boots","accessory"]:
        var b := Button.new(); b.custom_minimum_size=Vector2(58,58); b.text="◇\n%s\n%s" % [_slot_name(slot),_equipped_name(slot)]; b.add_theme_font_size_override("font_size",8); b.add_theme_color_override("font_color",Color(0.84,0.81,0.7)); b.add_theme_stylebox_override("normal",_style(Color(0.055,0.059,0.065,0.95),Color(0.49,0.39,0.24,0.8),1)); b.pressed.connect(_unequip.bind(slot)); slots.add_child(b); slot_labels[slot]=b
    var stats := Label.new(); var totals: Dictionary=GameState.stat_totals(); stats.text="♥  %d / %d     ◈  %d   ⚔  %d   ✧  %d\nSAVUNMA  %d   KRİTİK  %d%%   HAREKET  %d%%" % [GameState.run_data.get("player",{}).get("health",100),totals.get("max_health",100),GameState.run_data.get("player",{}).get("mana",100),totals.get("attack",0),totals.get("magic_damage",0),totals.get("defense",0),totals.get("critical_chance",0),totals.get("attack_speed",0)]; stats.add_theme_font_size_override("font_size",11); stats.add_theme_color_override("font_color",Color(0.85,0.86,0.81)); root.add_child(stats)
    var inventory_header := HBoxContainer.new(); root.add_child(inventory_header)
    var inventory_title := Label.new(); inventory_title.text="ENVANTER  ·  %d / %d" % [GameState.run_data.get("inventory",[]).size(),GameState.INVENTORY_CAPACITY]; inventory_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL; inventory_title.add_theme_color_override("font_color",Color(0.88,0.75,0.49)); inventory_header.add_child(inventory_title)
    var filter_row := HBoxContainer.new(); filter_row.add_theme_constant_override("separation",4)
    var filter_scroll := ScrollContainer.new(); filter_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO; filter_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED; filter_scroll.custom_minimum_size.y=35; root.add_child(filter_scroll); filter_scroll.add_child(filter_row)
    for pair in [["Tümü",""],["Silah","weapon"],["Başlık","helmet"],["Zırh","armor"],["Bot","boots"],["Aksesuar","accessory"]]:
        var f:=Button.new(); f.text=pair[0]; f.custom_minimum_size=Vector2(68,31); f.add_theme_font_size_override("font_size",9); f.pressed.connect(_set_filter.bind(pair[1])); filter_row.add_child(f)
    var scroll := ScrollContainer.new(); scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL; scroll.custom_minimum_size.y=145; root.add_child(scroll)
    grid=GridContainer.new(); grid.columns=5; grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL; grid.add_theme_constant_override("h_separation",4); grid.add_theme_constant_override("v_separation",4); scroll.add_child(grid)
    detail=VBoxContainer.new(); detail.custom_minimum_size.y=152; detail.add_theme_constant_override("separation",3); root.add_child(detail)
    _refresh_grid()

func _layout_panel() -> void:
    if not is_instance_valid(panel_node): return
    var available := get_viewport_rect().size
    var height := minf(900.0, available.y-20.0)
    panel_node.position=Vector2(12.0,(available.y-height)*0.5)
    panel_node.size=Vector2(available.x-24.0,height)

func _refresh_grid() -> void:
    if not is_instance_valid(grid): return
    for child in grid.get_children(): child.queue_free()
    for slot: String in slot_labels.keys(): slot_labels[slot].text="%s\n%s" % [_slot_name(slot),_equipped_name(slot)]
    var defs: Array=EquipmentRules.load_catalog(DEFINITIONS_PATH)
    var inventory: Array=GameState.run_data.get("inventory",[])
    for item: Dictionary in inventory:
        var def: Dictionary={}
        for d: Dictionary in defs:
            if d.id==item.definition_id: def=d; break
        if def.is_empty() or (not filter_category.is_empty() and def.category!=filter_category): continue
        var b:=Button.new(); b.custom_minimum_size=Vector2(68,76); b.text=str(def.get("name",{}).get("tr","Eşya")).substr(0,9); b.add_theme_font_size_override("font_size",8); b.add_theme_color_override("font_color",_rarity_color(str(def.rarity))); b.expand_icon=true; b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER; b.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP; b.add_theme_stylebox_override("normal",_style(Color(0.025,0.035,0.052,0.96),_rarity_color(str(def.rarity)),1)); b.add_theme_stylebox_override("hover",_style(Color(0.07,0.08,0.10,0.98),_rarity_color(str(def.rarity)),2))
        var icon_path:=str(def.get("icon_path", ""))
        if not icon_path.is_empty() and ResourceLoader.exists(icon_path): b.icon=load(icon_path)
        b.pressed.connect(_inspect.bind(item.instance_id)); grid.add_child(b)
    var shown := 0
    for item: Dictionary in inventory:
        var def := GameState._find_definition(str(item.get("definition_id", "")))
        if not filter_category.is_empty() and str(def.get("category", "")) != filter_category: continue
        shown += 1
    for _index in range(mini(GameState.INVENTORY_CAPACITY-shown,25-shown)):
        var empty := Button.new(); empty.custom_minimum_size=Vector2(68,76); empty.text="◇"; empty.disabled=true; empty.add_theme_font_size_override("font_size",14); empty.add_theme_color_override("font_color",Color(0.36,0.39,0.41,0.7)); empty.add_theme_stylebox_override("normal",_style(Color(0.025,0.034,0.051,0.82),Color(0.2,0.24,0.27,0.42))); grid.add_child(empty)
    _render_detail()

func _inspect(instance_id: String) -> void:
    selected_instance=instance_id; _render_detail()

func _render_detail() -> void:
    if not is_instance_valid(detail): return
    for child in detail.get_children(): child.queue_free()
    if selected_instance.is_empty():
        var hint:=Label.new(); hint.text="Eşya seçerek özelliklerini görüntüle."; hint.add_theme_font_size_override("font_size",10); detail.add_child(hint); return
    var instance: Dictionary=GameState._find_instance(selected_instance)
    if instance.is_empty(): return
    var def: Dictionary=GameState._find_definition(str(instance.get("definition_id", "")))
    var row:=HBoxContainer.new(); row.add_theme_constant_override("separation",7); detail.add_child(row)
    var icon_path:=str(def.get("icon_path", ""))
    if not icon_path.is_empty() and ResourceLoader.exists(icon_path):
        var art:=TextureRect.new(); art.custom_minimum_size=Vector2(54,54); art.texture=load(icon_path); art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; art.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST; row.add_child(art)
    var text_column:=VBoxContainer.new(); text_column.size_flags_horizontal=Control.SIZE_EXPAND_FILL; row.add_child(text_column)
    var title:=Label.new(); title.text=str(def.get("name",{}).get("tr","Eşya")); title.add_theme_font_size_override("font_size",12); title.add_theme_color_override("font_color",_rarity_color(str(def.get("rarity","common")))); text_column.add_child(title)
    var rarity:=Label.new(); rarity.text="%s  ·  %s" % [str(def.get("rarity","common")).to_upper(),_slot_name(str(def.get("slot","weapon")))]; rarity.add_theme_font_size_override("font_size",8); rarity.add_theme_color_override("font_color",Color(0.69,0.71,0.7)); text_column.add_child(rarity)
    var text:=Label.new(); text.text="%s\n%s\n%s" % [str(def.get("description",{}).get("tr","")),str(def.get("lore",{}).get("tr","")),str(def.get("stats",{}))]; text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; text.add_theme_font_size_override("font_size",9); text.add_theme_color_override("font_color",Color(0.83,0.84,0.8)); text_column.add_child(text)
    var actions:=HBoxContainer.new(); detail.add_child(actions)
    var equip:=Button.new(); equip.text="KUŞAN"; equip.pressed.connect(func(): equipment_action_requested.emit("equip", selected_instance)); actions.add_child(equip)
    var fav:=Button.new(); fav.text="FAVORİ" if not instance.get("favorite",false) else "★ FAVORİ"; fav.pressed.connect(func(): instance.favorite=not instance.get("favorite",false); GameState.save_run(); _refresh_grid()); actions.add_child(fav)
    var discard:=Button.new(); discard.text="BIRAK"; discard.pressed.connect(func(): _discard(selected_instance)); actions.add_child(discard)

func _discard(id: String) -> void:
    var instance: Dictionary=GameState._find_instance(id)
    if instance.get("favorite",false): return
    for slot: String in GameState.run_data.equipment.keys():
        if GameState.run_data.equipment[slot]==id: GameState.unequip_slot(slot)
    GameState.run_data.inventory.erase(instance); GameState.save_run(); selected_instance=""; _refresh_grid()

func _unequip(slot: String) -> void:
    equipment_action_requested.emit("unequip", slot)
func _set_filter(category: String) -> void:
    filter_category=category; _refresh_grid()
func _equipped_name(slot: String) -> String:
    var id: String=str(GameState.run_data.get("equipment",{}).get(slot,""))
    if id.is_empty(): return "Boş"
    var instance: Dictionary=GameState._find_instance(id); var def: Dictionary=GameState._find_definition(str(instance.get("definition_id","")))
    return str(def.get("name",{}).get("tr","Eşya"))
func _slot_name(slot: String) -> String:
    return {"helmet":"BAŞLIK","weapon":"SİLAH","armor":"ZIRH","boots":"BOT","accessory":"AKSESUAR"}.get(slot,slot)
func _rarity_color(rarity: String) -> Color:
    return {"common":Color(0.72,0.75,0.76),"uncommon":Color(0.42,0.72,0.49),"rare":Color(0.4,0.67,0.94),"epic":Color(0.69,0.46,0.91),"legendary":Color(0.94,0.71,0.31),"mythic":Color(0.91,0.31,0.37)}.get(rarity,Color.WHITE)
func _style(fill: Color, border: Color, width: int=1) -> StyleBoxFlat:
    var style:=StyleBoxFlat.new(); style.bg_color=fill; style.border_color=border; style.set_border_width_all(width); style.set_corner_radius_all(6); style.content_margin_left=9; style.content_margin_right=9; style.content_margin_top=8; style.content_margin_bottom=8; return style

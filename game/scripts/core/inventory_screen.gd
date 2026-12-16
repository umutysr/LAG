extends Control

signal closed
const DEFINITIONS_PATH := "res://resources/catalogs/equipment_definitions.json"
const HERO_TEXTURE := preload("res://assets/characters/player/wanderer_idle.png")
var selected_instance := ""
var grid: GridContainer
var detail: VBoxContainer
var slot_labels: Dictionary = {}
var filter_category := ""
var panel_node: PanelContainer

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var veil := ColorRect.new()
    veil.color = Color(0.008, 0.012, 0.025, 0.9)
    veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(veil)
    panel_node=PanelContainer.new()
    panel_node.add_theme_stylebox_override("panel", _style(Color(0.035,0.045,0.066,0.99),Color(0.58,0.43,0.22,0.95),2))
    add_child(panel_node)
    resized.connect(_layout_panel)
    _layout_panel()
    var root := VBoxContainer.new()
    root.add_theme_constant_override("separation", 5)
    panel_node.add_child(root)
    var header := HBoxContainer.new(); root.add_child(header)
    var title := Label.new(); title.text="YOLCU  ·  ENVANTER"; title.size_flags_horizontal=Control.SIZE_EXPAND_FILL; title.add_theme_font_size_override("font_size",15); title.add_theme_color_override("font_color",Color(0.9,0.77,0.49)); header.add_child(title)
    var close := Button.new(); close.text="KAPAT"; close.custom_minimum_size=Vector2(72,34); close.pressed.connect(func(): closed.emit()); header.add_child(close)
    var currency := Label.new(); currency.text="SEV. 1    ALTIN %d    RUH %d" % [GameState.run_data.get("gold",0),GameState.run_data.get("souls",0)]; currency.add_theme_font_size_override("font_size",11); currency.add_theme_color_override("font_color",Color(0.72,0.75,0.72)); root.add_child(currency)
    var hero_row := HBoxContainer.new(); hero_row.custom_minimum_size.y=108; hero_row.add_theme_constant_override("separation",8); root.add_child(hero_row)
    var hero := TextureRect.new(); hero.texture=HERO_TEXTURE; hero.custom_minimum_size=Vector2(74,104); hero.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; hero.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; hero.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST; hero_row.add_child(hero)
    var slots := HFlowContainer.new(); slots.size_flags_horizontal=Control.SIZE_EXPAND_FILL; slots.add_theme_constant_override("h_separation",4); slots.add_theme_constant_override("v_separation",4); hero_row.add_child(slots)
    for slot in ["helmet","weapon","armor","boots","accessory"]:
        var b := Button.new(); b.custom_minimum_size=Vector2(68,42); b.text="%s\n%s" % [_slot_name(slot),_equipped_name(slot)]; b.add_theme_font_size_override("font_size",9); b.pressed.connect(_unequip.bind(slot)); slots.add_child(b); slot_labels[slot]=b
    var stats := Label.new(); var totals: Dictionary=GameState.stat_totals(); stats.text="SAĞLIK  %d   MANA  100   SALDIRI  %d   SAVUNMA  %d\nKRİTİK  %d%%   BÜYÜ  %d   HIZ  %d%%" % [totals.get("max_health",100),totals.get("attack",0),totals.get("defense",0),totals.get("critical_chance",0),totals.get("magic_damage",0),totals.get("attack_speed",0)]; stats.add_theme_font_size_override("font_size",10); stats.add_theme_color_override("font_color",Color(0.82,0.84,0.79)); root.add_child(stats)
    var inventory_header := HBoxContainer.new(); root.add_child(inventory_header)
    var inventory_title := Label.new(); inventory_title.text="ENVANTER  ·  %d / %d" % [GameState.run_data.get("inventory",[]).size(),GameState.INVENTORY_CAPACITY]; inventory_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL; inventory_title.add_theme_color_override("font_color",Color(0.88,0.75,0.49)); inventory_header.add_child(inventory_title)
    var filter_row := HBoxContainer.new(); filter_row.add_theme_constant_override("separation",4)
    var filter_scroll := ScrollContainer.new(); filter_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO; filter_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED; filter_scroll.custom_minimum_size.y=35; root.add_child(filter_scroll); filter_scroll.add_child(filter_row)
    for pair in [["Tümü",""],["Silah","weapon"],["Başlık","helmet"],["Zırh","armor"],["Bot","boots"],["Aksesuar","accessory"]]:
        var f:=Button.new(); f.text=pair[0]; f.custom_minimum_size=Vector2(68,31); f.add_theme_font_size_override("font_size",9); f.pressed.connect(_set_filter.bind(pair[1])); filter_row.add_child(f)
    var scroll := ScrollContainer.new(); scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL; scroll.custom_minimum_size.y=145; root.add_child(scroll)
    grid=GridContainer.new(); grid.columns=4; grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL; grid.add_theme_constant_override("h_separation",4); grid.add_theme_constant_override("v_separation",4); scroll.add_child(grid)
    detail=VBoxContainer.new(); detail.custom_minimum_size.y=132; detail.add_theme_constant_override("separation",2); root.add_child(detail)
    _refresh_grid()

func _layout_panel() -> void:
    if not is_instance_valid(panel_node): return
    var available := get_viewport_rect().size
    var height := minf(830.0, available.y-24.0)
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
        var b:=Button.new(); b.custom_minimum_size=Vector2(72,68); b.text=str(def.get("name",{}).get("tr","Eşya")).substr(0,10); b.add_theme_font_size_override("font_size",9); b.add_theme_color_override("font_color",_rarity_color(str(def.rarity))); b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER; b.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
        var icon_path:=str(def.get("icon_path", ""))
        if not icon_path.is_empty() and ResourceLoader.exists(icon_path): b.icon=load(icon_path)
        b.pressed.connect(_inspect.bind(item.instance_id)); grid.add_child(b)
    var shown := 0
    for item: Dictionary in inventory:
        var def := GameState._find_definition(str(item.get("definition_id", "")))
        if not filter_category.is_empty() and str(def.get("category", "")) != filter_category: continue
        shown += 1
    for _index in range(mini(GameState.INVENTORY_CAPACITY-shown,25-shown)):
        var empty := Button.new(); empty.custom_minimum_size=Vector2(72,68); empty.text="·"; empty.disabled=true; empty.add_theme_font_size_override("font_size",18); empty.add_theme_color_override("font_color",Color(0.36,0.39,0.41,0.7)); empty.add_theme_stylebox_override("normal",_style(Color(0.025,0.034,0.051,0.82),Color(0.2,0.24,0.27,0.42))); grid.add_child(empty)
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
    var text:=Label.new(); text.text="%s  ·  %s" % [str(def.get("description",{}).get("tr","")),str(def.get("stats",{}))]; text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; text.add_theme_font_size_override("font_size",9); text_column.add_child(text)
    var actions:=HBoxContainer.new(); detail.add_child(actions)
    var equip:=Button.new(); equip.text="KUŞAN"; equip.pressed.connect(func(): GameState.equip_item(selected_instance); _refresh_grid()); actions.add_child(equip)
    var fav:=Button.new(); fav.text="FAVORİ" if not instance.get("favorite",false) else "★ FAVORİ"; fav.pressed.connect(func(): instance.favorite=not instance.get("favorite",false); GameState.save_run(); _refresh_grid()); actions.add_child(fav)
    var discard:=Button.new(); discard.text="BIRAK"; discard.pressed.connect(func(): _discard(selected_instance)); actions.add_child(discard)

func _discard(id: String) -> void:
    var instance: Dictionary=GameState._find_instance(id)
    if instance.get("favorite",false): return
    for slot: String in GameState.run_data.equipment.keys():
        if GameState.run_data.equipment[slot]==id: GameState.unequip_slot(slot)
    GameState.run_data.inventory.erase(instance); GameState.save_run(); selected_instance=""; _refresh_grid()

func _unequip(slot: String) -> void:
    GameState.unequip_slot(slot); _refresh_grid()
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

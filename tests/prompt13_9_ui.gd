extends "res://tests/fixture13_7.gd"

func fits(label: Label, size: Vector2i) -> void:
	check(Rect2(Vector2.ZERO,Vector2(size)).encloses(label.get_global_rect()), "Korean label inside viewport " + str(label.name) + " " + str(size))
	var font := label.get_theme_font("font")
	var font_size := label.get_theme_font_size("font_size")
	for line in label.text.split("\n"):
		check(font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x <= label.size.x+1, "Korean line fits width " + line)
	check(label.get_minimum_size().y <= label.size.y+1,"Korean multiline height fits " + str(label.name))

func run_checks() -> void:
	await starter_main()
	var day: DayManager = mart.get_node("DayManager")
	var font := day.clock_label.get_theme_font("font")
	var title_font := day.result_label.get_theme_font("font")
	var banner_title_font := day.event_banner.title.get_theme_font("font")
	var checkout_title: Label = mart.get_node("Customers").checkout._title
	check(font.resource_path.ends_with("Pretendard-SemiBold.otf"),"HUD uses bundled Pretendard SemiBold")
	check(title_font.resource_path.ends_with("Cafe24Ssurround-v2.0.ttf") and banner_title_font.resource_path.ends_with("Cafe24Ssurround-v2.0.ttf"),"Result and event headings use bundled Cafe24 Ssurround")
	check(checkout_title.get_theme_font("font").resource_path.ends_with("Cafe24Ssurround-v2.0.ttf"),"Checkout heading uses bundled Cafe24 Ssurround")
	check(ResourceLoader.load("res://resources/ui/korean_theme.tres") is Theme,"global Korean Theme loads without OS-installed fonts")
	for glyph in "총매출손실순수익미결제도난화재파손음식소비배치먹기":
		check(font.has_char(glyph.unicode_at(0)),"configured font supports Korean glyph " + glyph)
	check(ProductCatalog.ids().size() == 18 and ProductCatalog.DEFINITIONS.size() == 19,"18 live products and legacy catalog preserved")
	for data: ProductDefinition in ProductCatalog.DEFINITIONS:
		check(UiText.PRODUCTS.has(String(data.id)),"Korean aim name exists " + String(data.id))
		check(data.display_name.is_valid_ascii_identifier() or data.display_name.contains(" "),"English world catalog name retained " + data.display_name)
	var cereal_shelf: StockShelf = mart.get_node("Shelves/ZoneSection0_3_cereal")
	check(cereal_shelf._label.text == "CAN" and mart.get_node("Shelves/CerealShelf")._label.text == "CEREAL", "world shelf category sign remains English")
	var package_product: GrabbableBody = cereal_shelf.stocked_objects[0]
	check(package_product.get_node("Label").text.contains(package_product.display_name), "physical package/product print remains English")
	for data in [preload("res://data/weapons/bat.tres"),preload("res://data/weapons/sledgehammer.tres"),preload("res://data/weapons/broom.tres")]:
		check(UiText.weapon(data.display_name) != data.display_name,"Korean held weapon name " + data.display_name)
	check(day.economy_hud.sales_label.text.begins_with("매출") and day.economy_hud.losses_label.text.begins_with("손실"),"Korean economy HUD uses live totals")
	for size in [Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size = size
		await frames(3)
		for kind in EventBanner.MESSAGES:
			day.event_banner.clear_pending()
			day.event_banner.seen.erase(kind)
			day.event_banner.announce(kind)
			await frames(2)
			fits(day.event_banner.title,size)
			fits(day.event_banner.description,size)
			for other in [day.clock_label,day.economy_hud.sales_label,interaction.context_prompt,interaction.weapon_info]:
				check(not day.event_banner.panel.get_global_rect().intersects(other.get_global_rect()),"Korean banner separate from critical UI " + String(kind))
		for label in [day.clock_label,day.economy_hud.sales_label,day.economy_hud.losses_label,mart.get_node("Customers")._spawn_label,mart.get_node("Delivery")._hud,mart.get_node("TeamLife").label]: fits(label,size)
	day.event_banner.clear_pending()
	day.end_day()
	await frames(150)
	check(day.result_label.text.contains("영업 완료") and day.result_events.text.contains("다음 날"),"Korean Result heading and confirmation")
	for title in UiText.LOSSES.values(): check(day.result_details.text.contains(title),"all actual loss categories localized " + title)
	for size in [Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size = size
		await frames(3)
		for label in [day.result_label,day.result_details,day.result_events]: fits(label,size)
		check(not day.result_details.get_global_rect().intersects(day.result_events.get_global_rect()),"Korean Result columns separate " + str(size))
	print("Prompt 13.10 UI fonts and Korean layouts completed; failures: ",failures)
	quit(1 if failures else 0)

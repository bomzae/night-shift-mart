extends "res://tests/prompt14_19_returns.gd"

func run_checks() -> void:
	for key in ProductCatalog.ids():
		if key in SECOND_GROUP: continue
		await return_pair(ProductCatalog.find(key).shelf_name,"",true)
		await launch(key)
	main.queue_free()
	await frames(4)
	print("primary floor recoveries completed failures: ", failures)
	quit(1 if failures else 0)

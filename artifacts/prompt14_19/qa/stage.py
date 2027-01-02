# Run in an imported isolated Godot test copy; pull the baseline read-only.
from pathlib import Path
import subprocess, sys
dest=Path(sys.argv[1])/ "tests"
def original(f):
    return subprocess.check_output(['git','show','00da31d:'+f]).decode("utf-8")
def emit(f,text):
    (dest/f).write_bytes(text.replace('Input.mouse_mode','HeadlessTestInput.mouse_mode').encode("utf8"))
before=original("scripts/systems/mart_graybox.gd").replace("AutoStock.new()", 'preload("res://tests/stock_before19.gd").new()').replace("in ProductCatalog.DEFINITIONS:", "in previous_shelves():")
before+='''
func previous_shelves() -> Array:
	var result := []
	for entry: ProductDefinition in ProductCatalog.DEFINITIONS:
		if entry.id==&"rice_bag" or entry.id==&"detergent":
			result.append(load("res://tests/old_" + String(entry.id) + ".tres"))
		else: result.append(entry)
	return result
'''
for key in ["rice_bag","detergent"]:
    emit("old_"+key+".tres",original("data/products/"+key+".tres"))
emit("mart_before19.gd",before)
emit("stock_before19.gd",original("scripts/systems/auto_stock.gd").replace("class_name AutoStock",""))
emit("before19.tscn",original("scenes/mart/mart_graybox.tscn").replace("scripts/systems/mart_graybox.gd","tests/mart_before19.gd"))
emit("main_before19.gd",original("scripts/main.gd").replace("scenes/mart/mart_graybox.tscn","tests/before19.tscn"))
emit("main_before19.tscn",original("scenes/main/main.tscn").replace("scripts/main.gd","tests/main_before19.gd"))
emit("prompt14_19_film.gd",Path(__file__).with_name("film.gd").read_text(encoding="utf8"))

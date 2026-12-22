class_name Store
extends RefCounted
## Kayıt deposu. Web'de localStorage kullanılır: 2D oyun aynı adreste IndexedDB kullandığı için
## iki oyun birbirinin kaydına dokunamaz. Diğer platformlarda user:// dosyası.

const PRE := "ucsancak3d_"

static func _js(code: String):
	return JavaScriptBridge.eval("(function(){try{" + code + "}catch(e){return null}})()", true)

static func read(k: String) -> String:
	if OS.has_feature("web"):
		var r = _js("return localStorage.getItem(" + JSON.stringify(PRE + k) + ")")
		return r if r is String else ""
	var p := "user://" + k + ".json"
	return FileAccess.get_file_as_string(p) if FileAccess.file_exists(p) else ""

static func write(k: String, txt: String) -> void:
	if OS.has_feature("web"):
		_js("localStorage.setItem(" + JSON.stringify(PRE + k) + "," + JSON.stringify(txt) + ");return 1")
		return
	var f := FileAccess.open("user://" + k + ".json", FileAccess.WRITE)
	if f:
		f.store_string(txt)

static func has(k: String) -> bool:
	return read(k) != ""

static func remove(k: String) -> void:
	if OS.has_feature("web"):
		_js("localStorage.removeItem(" + JSON.stringify(PRE + k) + ");return 1")
		return
	var p := "user://" + k + ".json"
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

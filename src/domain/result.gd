extends RefCounted


static func success(message: String = "") -> Dictionary:
	return {"ok": true, "error_code": "", "message": message}


static func failure(code: String, message: String) -> Dictionary:
	return {"ok": false, "error_code": code, "message": message}

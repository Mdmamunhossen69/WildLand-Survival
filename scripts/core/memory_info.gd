extends RefCounted
## Memory use in megabytes. Zero or less means the platform does not report it.


static func read() -> Dictionary:
	return {
		"process": process_mb(),
		# Engine allocations; only counted in debug builds.
		"engine": OS.get_static_memory_usage() / 1048576.0,
		"video": RenderingServer.get_rendering_info(
				RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0,
	}


## Resident memory of the whole game process (Android and Linux).
static func process_mb() -> float:
	var file: FileAccess = FileAccess.open("/proc/self/status", FileAccess.READ)
	if file == null:
		return -1.0
	for i in 100:
		var line: String = file.get_line()
		if line.begins_with("VmRSS:"):
			return line.get_slice(":", 1).strip_edges().get_slice(" ", 0).to_float() / 1024.0
		if file.eof_reached():
			break
	return -1.0


static func text(megabytes: float) -> String:
	return "%d MB" % roundi(megabytes) if megabytes > 0.0 else "n/a"

extends Node

const VIDEOS_DIR: String = "res://assets/minigames/kahlung_mit_luca/videos"
const CACHE_DIR: String = "user://kahlung_video_cache"
const CACHE_VERSION: String = "v2"

const FIXED_VIDEO_ORDER: Array[String] = [
	"ratatouille",
	"tacos",
	"tiramisu",
	"fish_&_chips",
	"spaghetti_carbonara",
	"zwiebelsuppe",
	"chicken_tikke_masala",
	"pistazien_eiscreme",
	"lasagne",
	"mac_&_cheese",
	"ravioli",
	"bolognese",
	"pesto_pasta"
]

signal video_cached(abs_cache: String, res_cache: String, error_msg: String)

var _queue: Array[Dictionary] = []
var _pending_keys: Dictionary = {} # abs_cache -> true
var _active_jobs: Dictionary = {} # abs_cache -> Thread
var _max_parallel: int = 2
var _is_exiting: bool = false

func _exit_tree():
	_is_exiting = true
	_queue.clear()
	for key in _active_jobs.keys():
		var th: Thread = _active_jobs[key]
		if th != null and th.is_started():
			th.wait_to_finish()
	_active_jobs.clear()
	_pending_keys.clear()

func scan_videos() -> Array:
	var global_dir: String = ProjectSettings.globalize_path(VIDEOS_DIR)
	if not DirAccess.dir_exists_absolute(global_dir):
		DirAccess.make_dir_recursive_absolute(global_dir)

	var found_by_stem: Dictionary = {}
	var dir: DirAccess = DirAccess.open(VIDEOS_DIR)
	if dir == null:
		dir = DirAccess.open(global_dir)

	if dir != null:
		dir.list_dir_begin()
		var fname: String = dir.get_next()
		while fname != "":
			if not dir.current_is_dir() and not fname.begins_with("."):
				var lower: String = fname.to_lower()
				if not lower.ends_with(".import"):
					var ext: String = fname.get_extension().to_lower()
					var stem: String = fname.get_basename()
					if ext == "mp4" or ext == "ogv":
						var stem_key: String = stem.to_lower()
						if not found_by_stem.has(stem_key) or ext == "mp4":
							found_by_stem[stem_key] = {
								"path": VIDEOS_DIR.path_join(fname),
								"abs_path": global_dir.path_join(fname),
								"stem": stem,
								"ext": ext,
								"title": format_dish_title(stem)
							}
			fname = dir.get_next()
		dir.list_dir_end()

	var videos: Array = []
	for key in found_by_stem.keys():
		videos.append(found_by_stem[key])
	videos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa: String = str(a.get("stem", "")).to_lower()
		var sb: String = str(b.get("stem", "")).to_lower()
		var ia: int = FIXED_VIDEO_ORDER.find(sa)
		var ib: int = FIXED_VIDEO_ORDER.find(sb)
		if ia != -1 and ib != -1:
			return ia < ib
		if ia != -1:
			return true
		if ib != -1:
			return false
		return sa < sb
	)
	return videos

func format_dish_title(stem: String) -> String:
	var cleaned: String = stem.replace("_", " ").replace("-", " ").strip_edges()
	var parts: PackedStringArray = cleaned.split(" ", false)
	var formatted_parts: Array[String] = []
	for p in parts:
		if p.is_empty():
			continue
		if p == p.to_lower():
			formatted_parts.append(p.substr(0, 1).to_upper() + p.substr(1))
		else:
			formatted_parts.append(p)
	if formatted_parts.is_empty():
		return "Unbekanntes Gericht"
	return " ".join(formatted_parts)

func sanitize_cache_stem(stem: String) -> String:
	var out: String = ""
	for i in range(stem.length()):
		var c: String = stem[i]
		var code: int = c.unicode_at(0)
		if (code >= 48 and code <= 57) or (code >= 65 and code <= 90) or (code >= 97 and code <= 122) or c == "_":
			out += c
		else:
			out += "_"
	if out.is_empty():
		return "video"
	return out

func build_cache_paths(item: Dictionary) -> Dictionary:
	var abs_src: String = str(item.get("abs_path", ProjectSettings.globalize_path(str(item.get("path", "")))))
	var fsize: int = 0
	var f: FileAccess = FileAccess.open(abs_src, FileAccess.READ)
	if f != null:
		fsize = int(f.get_length())
		f = null
	var mtime: int = int(FileAccess.get_modified_time(abs_src))
	var clean_stem: String = sanitize_cache_stem(str(item.get("stem", "video")))
	var base_key: String = "%s_%s_%d_%d" % [CACHE_VERSION, clean_stem, fsize, mtime]
	var cache_res: String = CACHE_DIR.path_join(base_key + ".ogv")
	var cache_abs: String = ProjectSettings.globalize_path(cache_res)
	var last_frame_res: String = CACHE_DIR.path_join(base_key + "_last.jpg")
	var last_frame_abs: String = ProjectSettings.globalize_path(last_frame_res)
	return {
		"res": cache_res,
		"abs": cache_abs,
		"last_frame_res": last_frame_res,
		"last_frame_abs": last_frame_abs
	}

func is_cached(item: Dictionary) -> bool:
	var ext: String = str(item.get("ext", ""))
	if ext == "ogv":
		return true
	var cache: Dictionary = build_cache_paths(item)
	return FileAccess.file_exists(str(cache.get("abs", "")))

func get_playable_path(item: Dictionary) -> String:
	var ext: String = str(item.get("ext", ""))
	if ext == "ogv":
		return str(item.get("path", ""))
	var cache: Dictionary = build_cache_paths(item)
	if FileAccess.file_exists(str(cache.get("abs", ""))):
		return str(cache.get("res", ""))
	return ""

func get_cached_last_frame_texture(item: Dictionary) -> Texture2D:
	if item.is_empty():
		return null
	var cache: Dictionary = build_cache_paths(item)
	var last_frame_abs: String = str(cache.get("last_frame_abs", ""))
	if last_frame_abs.is_empty() or not FileAccess.file_exists(last_frame_abs):
		return null
	var img: Image = Image.load_from_file(last_frame_abs)
	if img == null or img.is_empty():
		return null
	return ImageTexture.create_from_image(img)

func get_or_extract_last_frame_texture(item: Dictionary) -> Texture2D:
	if item.is_empty():
		return null
	var cached_tex: Texture2D = get_cached_last_frame_texture(item)
	if cached_tex != null:
		return cached_tex

	var abs_src: String = str(item.get("abs_path", ProjectSettings.globalize_path(str(item.get("path", "")))))
	if abs_src.is_empty() or not FileAccess.file_exists(abs_src):
		return null
	var cache: Dictionary = build_cache_paths(item)
	var last_frame_abs: String = str(cache.get("last_frame_abs", ""))
	if last_frame_abs.is_empty():
		return null

	var ffmpeg_bin: String = _resolve_ffmpeg_bin()
	if ffmpeg_bin.is_empty():
		return null
	if _extract_last_frame_sync(abs_src, last_frame_abs, ffmpeg_bin):
		return get_cached_last_frame_texture(item)
	return null

func get_cached_count(pool: Array) -> int:
	var count: int = 0
	for item in pool:
		if item is Dictionary and is_cached(item):
			count += 1
	return count

func start_prewarm_all(max_parallel: int = 2):
	if _is_exiting:
		return
	_max_parallel = maxi(_max_parallel, max_parallel)
	var pool: Array = scan_videos()
	for entry in pool:
		if not (entry is Dictionary):
			continue
		var item: Dictionary = entry
		if str(item.get("ext", "")) != "mp4":
			continue
		var cache: Dictionary = build_cache_paths(item)
		var abs_cache: String = str(cache.get("abs", ""))
		var abs_last_frame: String = str(cache.get("last_frame_abs", ""))
		if FileAccess.file_exists(abs_cache) and FileAccess.file_exists(abs_last_frame):
			continue
		if _pending_keys.has(abs_cache):
			continue
		_pending_keys[abs_cache] = true
		_queue.append({
			"abs_mp4": str(item.get("abs_path", "")),
			"abs_cache": abs_cache,
			"res_cache": str(cache.get("res", "")),
			"abs_last_frame": abs_last_frame
		})
	_pump_queue()

func prioritize_item(item: Dictionary, max_parallel: int = 3):
	if _is_exiting:
		return
	_max_parallel = maxi(_max_parallel, max_parallel)
	if str(item.get("ext", "")) != "mp4":
		return
	var cache: Dictionary = build_cache_paths(item)
	var abs_cache: String = str(cache.get("abs", ""))
	var abs_last_frame: String = str(cache.get("last_frame_abs", ""))
	if FileAccess.file_exists(abs_cache) and FileAccess.file_exists(abs_last_frame):
		return
	if _active_jobs.has(abs_cache):
		_pump_queue()
		return

	# Falls schon in Queue: ganz nach vorn schieben
	for idx in range(_queue.size()):
		if str(_queue[idx].get("abs_cache", "")) == abs_cache:
			var job: Dictionary = _queue[idx]
			_queue.remove_at(idx)
			_queue.push_front(job)
			_pump_queue()
			return

	_pending_keys[abs_cache] = true
	_queue.push_front({
		"abs_mp4": str(item.get("abs_path", "")),
		"abs_cache": abs_cache,
		"res_cache": str(cache.get("res", "")),
		"abs_last_frame": abs_last_frame
	})
	_pump_queue()

func _pump_queue():
	if _is_exiting:
		return
	while _active_jobs.size() < _max_parallel and not _queue.is_empty():
		var job: Dictionary = _queue.pop_front()
		var abs_cache: String = str(job.get("abs_cache", ""))
		var abs_last_frame: String = str(job.get("abs_last_frame", ""))
		if FileAccess.file_exists(abs_cache) and FileAccess.file_exists(abs_last_frame):
			_pending_keys.erase(abs_cache)
			call_deferred("_emit_already_cached", abs_cache, str(job.get("res_cache", "")))
			continue
		var th: Thread = Thread.new()
		_active_jobs[abs_cache] = th
		th.start(Callable(self, "_worker_encode").bind(
			str(job.get("abs_mp4", "")),
			abs_cache,
			str(job.get("res_cache", "")),
			abs_last_frame
		))

func _emit_already_cached(abs_cache: String, res_cache: String):
	if not _is_exiting:
		video_cached.emit(abs_cache, res_cache, "")

func _extract_last_frame_sync(abs_src: String, abs_last_jpg: String, ffmpeg_bin: String) -> bool:
	if abs_last_jpg.is_empty():
		return false
	if FileAccess.file_exists(abs_last_jpg):
		return true
	if abs_src.is_empty() or not FileAccess.file_exists(abs_src) or ffmpeg_bin.is_empty():
		return false

	var cache_dir_abs: String = abs_last_jpg.get_base_dir()
	if not DirAccess.dir_exists_absolute(cache_dir_abs):
		DirAccess.make_dir_recursive_absolute(cache_dir_abs)

	var tmp_jpg: String = "%s.%d.%d.tmp.jpg" % [abs_last_jpg, OS.get_thread_caller_id(), Time.get_ticks_usec()]
	if FileAccess.file_exists(tmp_jpg):
		DirAccess.remove_absolute(tmp_jpg)

	var fast_args: PackedStringArray = PackedStringArray([
		"-y", "-loglevel", "error",
		"-sseof", "-1.0",
		"-i", abs_src,
		"-map", "0:v:0",
		"-f", "image2",
		"-update", "1",
		"-q:v", "2",
		tmp_jpg
	])
	var output: Array = []
	var exit_code: int = OS.execute(ffmpeg_bin, fast_args, output, true)
	if exit_code != 0 or not FileAccess.file_exists(tmp_jpg):
		if FileAccess.file_exists(tmp_jpg):
			DirAccess.remove_absolute(tmp_jpg)
		output.clear()
		var fallback_args: PackedStringArray = PackedStringArray([
			"-y", "-loglevel", "error",
			"-i", abs_src,
			"-map", "0:v:0",
			"-f", "image2",
			"-update", "1",
			"-q:v", "2",
			tmp_jpg
		])
		exit_code = OS.execute(ffmpeg_bin, fallback_args, output, true)

	if exit_code == 0 and FileAccess.file_exists(tmp_jpg):
		var rename_err: Error = DirAccess.rename_absolute(tmp_jpg, abs_last_jpg)
		if rename_err == OK and FileAccess.file_exists(abs_last_jpg):
			return true
		if FileAccess.file_exists(abs_last_jpg):
			DirAccess.remove_absolute(tmp_jpg)
			return true

	if FileAccess.file_exists(tmp_jpg):
		DirAccess.remove_absolute(tmp_jpg)
	return FileAccess.file_exists(abs_last_jpg)

func _worker_encode(abs_mp4: String, abs_cache: String, res_cache: String, abs_last_frame: String):
	var ffmpeg_bin: String = _resolve_ffmpeg_bin()
	if ffmpeg_bin.is_empty():
		call_deferred("_on_worker_done", abs_cache, "", "FFmpeg wurde nicht gefunden. Bitte starte Godot einmal neu oder installiere FFmpeg.")
		return

	_extract_last_frame_sync(abs_mp4, abs_last_frame, ffmpeg_bin)
	if FileAccess.file_exists(abs_cache):
		call_deferred("_on_worker_done", abs_cache, res_cache, "")
		return

	var cache_dir_abs: String = abs_cache.get_base_dir()
	if not DirAccess.dir_exists_absolute(cache_dir_abs):
		DirAccess.make_dir_recursive_absolute(cache_dir_abs)

	var tmp_cache: String = abs_cache + ".tmp.ogv"
	if FileAccess.file_exists(tmp_cache):
		DirAccess.remove_absolute(tmp_cache)

	var args: PackedStringArray = PackedStringArray([
		"-y", "-loglevel", "error",
		"-threads", "0",
		"-i", abs_mp4,
		"-map", "0:v:0",
		"-map", "0:a:0?",
		"-vf", "scale='min(854,iw)':-2",
		"-r", "24",
		"-c:v", "libtheora",
		"-q:v", "6",
		"-g", "48",
		"-c:a", "libvorbis",
		"-q:a", "4",
		"-ac", "2",
		"-ar", "44100",
		"-pix_fmt", "yuv420p",
		tmp_cache
	])
	var output: Array = []
	var exit_code: int = OS.execute(ffmpeg_bin, args, output, true)
	if exit_code == 0 and FileAccess.file_exists(tmp_cache):
		var rename_err: Error = DirAccess.rename_absolute(tmp_cache, abs_cache)
		if rename_err == OK and FileAccess.file_exists(abs_cache):
			call_deferred("_on_worker_done", abs_cache, res_cache, "")
			return

	if FileAccess.file_exists(tmp_cache):
		DirAccess.remove_absolute(tmp_cache)
	var err_tail: String = " ".join(PackedStringArray(output)).strip_edges()
	if not err_tail.is_empty():
		push_warning("Kahlung mit Luca FFmpeg Fehler: " + err_tail)
	call_deferred("_on_worker_done", abs_cache, "", "Die .mp4 Videodatei konnte nicht für Godot vorbereitet werden.")

func _on_worker_done(abs_cache: String, res_cache: String, error_msg: String):
	var th: Thread = _active_jobs.get(abs_cache, null)
	if th != null and th.is_started():
		th.wait_to_finish()
	_active_jobs.erase(abs_cache)
	_pending_keys.erase(abs_cache)

	if _is_exiting:
		return

	video_cached.emit(abs_cache, res_cache, error_msg)
	_pump_queue()

func _resolve_ffmpeg_bin() -> String:
	var candidates: Array[String] = ["ffmpeg"]
	var local_appdata: String = OS.get_environment("LOCALAPPDATA")
	if not local_appdata.is_empty():
		candidates.append(local_appdata.path_join("Microsoft/WinGet/Links/ffmpeg.exe"))
		var pkgs_dir: String = local_appdata.path_join("Microsoft/WinGet/Packages")
		_collect_winget_ffmpeg_candidates(pkgs_dir, candidates)
	candidates.append("C:/ffmpeg/bin/ffmpeg.exe")

	for candidate in candidates:
		if candidate != "ffmpeg" and not FileAccess.file_exists(candidate):
			continue
		var output: Array = []
		if OS.execute(candidate, PackedStringArray(["-version"]), output, true) == 0:
			return candidate
	return ""

func _collect_winget_ffmpeg_candidates(pkgs_dir: String, out_candidates: Array[String]):
	var d: DirAccess = DirAccess.open(pkgs_dir)
	if d == null:
		return
	d.list_dir_begin()
	var sub: String = d.get_next()
	while sub != "":
		if d.current_is_dir() and not sub.begins_with(".") and "ffmpeg" in sub.to_lower():
			var found: String = _find_exe_recursive(pkgs_dir.path_join(sub), "ffmpeg.exe", 3)
			if not found.is_empty():
				out_candidates.append(found)
		sub = d.get_next()
	d.list_dir_end()

func _find_exe_recursive(dir_path: String, target_name: String, max_depth: int) -> String:
	if max_depth < 0:
		return ""
	var direct: String = dir_path.path_join(target_name)
	if FileAccess.file_exists(direct):
		return direct
	if max_depth == 0:
		return ""
	var d: DirAccess = DirAccess.open(dir_path)
	if d == null:
		return ""
	d.list_dir_begin()
	var entry: String = d.get_next()
	while entry != "":
		if d.current_is_dir() and not entry.begins_with("."):
			var res: String = _find_exe_recursive(dir_path.path_join(entry), target_name, max_depth - 1)
			if not res.is_empty():
				d.list_dir_end()
				return res
		entry = d.get_next()
	d.list_dir_end()
	return ""

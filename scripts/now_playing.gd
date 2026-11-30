extends RefCounted
class_name NowPlaying

# Non-blocking system media detector for the pixel vinyl player.
# Runs platform queries on a background Thread with Mutex-protected double
# buffering so the 60 FPS main thread never stalls on OS.execute().
# Privacy guarantee: never logs titles/artists, never writes to disk, never
# makes network requests. Supports --demo-track for deterministic screenshots.

const DEMO_TRACKS := [
	{"title": "华新站 · 晚风", "artist": "深圳像素电台", "album": "福田夜行", "duration": 218.0},
	{"title": "深圳湾的落日", "artist": "海滨漫步者", "album": "红树林", "duration": 194.0},
	{"title": "深南大道 21:30", "artist": "三号线列车", "album": "霓虹天际", "duration": 242.0},
]

var _mutex := Mutex.new()
var _thread: Thread
var _running := false
var _demo_mode := false
var _demo_index := 0
var _demo_playing := true
var _demo_start_msec := 0
var _demo_pause_pos := 42.0
var _last_cmd_msec := -1000
var _pending_cmd := ""
var _nowplaying_bin := ""

var _snapshot: Dictionary = {
	"state": "idle",
	"title": "",
	"artist": "",
	"album": "",
	"source": "",
	"position": 0.0,
	"duration": 0.0,
	"controls": false,
	"updated_msec": 0,
}


func start(demo_mode: bool = false) -> void:
	_demo_mode = demo_mode or ("--demo-track" in OS.get_cmdline_args()) or ("--demo-track" in OS.get_cmdline_user_args())
	_demo_start_msec = Time.get_ticks_msec()
	if _demo_mode:
		_refresh_demo_snapshot()
		return
	if _running:
		return
	_nowplaying_bin = _find_nowplaying_cli()
	_running = true
	_thread = Thread.new()
	_thread.start(_worker_loop)


func stop() -> void:
	_mutex.lock()
	_running = false
	_mutex.unlock()
	if _thread != null and _thread.is_started():
		_thread.wait_to_finish()
	_thread = null


func snapshot() -> Dictionary:
	if _demo_mode:
		_refresh_demo_snapshot()
	_mutex.lock()
	var copy := _snapshot.duplicate()
	_mutex.unlock()
	return copy


func command(kind: String) -> void:
	var now_ms := Time.get_ticks_msec()
	if now_ms - _last_cmd_msec < 350:
		return
	_last_cmd_msec = now_ms
	if _demo_mode:
		match kind:
			"play_pause":
				if _demo_playing:
					var cur := _demo_pos()
					_demo_pause_pos = cur
					_demo_playing = false
				else:
					_demo_playing = true
					_demo_start_msec = Time.get_ticks_msec() - int(_demo_pause_pos * 1000.0)
			"next":
				_demo_index = posmod(_demo_index + 1, DEMO_TRACKS.size())
				_demo_pause_pos = 0.0
				_demo_start_msec = Time.get_ticks_msec()
				_demo_playing = true
			"prev":
				_demo_index = posmod(_demo_index - 1, DEMO_TRACKS.size())
				_demo_pause_pos = 0.0
				_demo_start_msec = Time.get_ticks_msec()
				_demo_playing = true
		_refresh_demo_snapshot()
		return
	_mutex.lock()
	_pending_cmd = kind
	_mutex.unlock()


func _demo_pos() -> float:
	var tr: Dictionary = DEMO_TRACKS[_demo_index]
	var dur := float(tr.duration)
	if not _demo_playing:
		return clampf(_demo_pause_pos, 0.0, dur)
	var elapsed := float(Time.get_ticks_msec() - _demo_start_msec) * 0.001 + 42.0
	return fposmod(elapsed, dur)


func _refresh_demo_snapshot() -> void:
	var tr: Dictionary = DEMO_TRACKS[_demo_index]
	var snap := {
		"state": "playing" if _demo_playing else "paused",
		"title": str(tr.title),
		"artist": str(tr.artist),
		"album": str(tr.album),
		"source": "Demo",
		"position": _demo_pos(),
		"duration": float(tr.duration),
		"controls": true,
		"updated_msec": Time.get_ticks_msec(),
	}
	_mutex.lock()
	_snapshot = snap
	_mutex.unlock()


static func _find_nowplaying_cli() -> String:
	for p in ["/opt/homebrew/bin/nowplaying-cli", "/usr/local/bin/nowplaying-cli"]:
		if FileAccess.file_exists(p):
			return p
	return ""


static func parse_osascript_output(raw: String) -> Dictionary:
	var text := raw.strip_edges()
	if text.is_empty():
		return _idle_snapshot()
	var parts := text.split("\t")
	if parts.size() < 6:
		return _idle_snapshot()
	var source := parts[0].strip_edges()
	var st := parts[1].strip_edges().to_lower()
	var title := parts[2].strip_edges()
	var artist := parts[3].strip_edges()
	var pos := parts[4].to_float()
	var dur := parts[5].to_float()
	var album := parts[6].strip_edges() if parts.size() > 6 else ""
	if title.is_empty() or st not in ["playing", "paused"]:
		return _idle_snapshot()
	return {
		"state": st,
		"title": title,
		"artist": artist,
		"album": album,
		"source": source,
		"position": maxf(0.0, pos),
		"duration": maxf(0.0, dur),
		"controls": true,
		"updated_msec": Time.get_ticks_msec(),
	}


static func _idle_snapshot() -> Dictionary:
	return {
		"state": "idle",
		"title": "",
		"artist": "",
		"album": "",
		"source": "",
		"position": 0.0,
		"duration": 0.0,
		"controls": false,
		"updated_msec": Time.get_ticks_msec(),
	}


func _worker_loop() -> void:
	while true:
		_mutex.lock()
		var keep := _running
		var cmd := _pending_cmd
		_pending_cmd = ""
		_mutex.unlock()
		if not keep:
			return
		if not cmd.is_empty():
			_execute_command(cmd)
		var next_snap := _poll_platform()
		_mutex.lock()
		_snapshot = next_snap
		keep = _running
		_mutex.unlock()
		if not keep:
			return
		var wait_ms := 1400 if str(next_snap.state) == "playing" else (3200 if str(next_snap.state) == "paused" else 6000)
		var slept := 0
		while slept < wait_ms:
			OS.delay_msec(150)
			slept += 150
			_mutex.lock()
			var still := _running
			var has_cmd := not _pending_cmd.is_empty()
			_mutex.unlock()
			if not still or has_cmd:
				break


func _poll_platform() -> Dictionary:
	if OS.get_name() != "macOS":
		return _idle_snapshot()
	if not _nowplaying_bin.is_empty():
		var out: Array = []
		var code := OS.execute(_nowplaying_bin, ["get", "playbackRate", "title", "artist", "elapsedTime", "duration", "album"], out, false)
		if code == 0 and not out.is_empty():
			var lines := str(out[0]).split("\n")
			if lines.size() >= 6:
				var rate := lines[0].strip_edges().to_float()
				var title := lines[1].strip_edges()
				if not title.is_empty() and title != "null":
					return {
						"state": "playing" if rate > 0.01 else "paused",
						"title": title,
						"artist": "" if lines[2].strip_edges() == "null" else lines[2].strip_edges(),
						"album": "" if lines[5].strip_edges() == "null" else lines[5].strip_edges(),
						"source": "Media",
						"position": maxf(0.0, lines[3].strip_edges().to_float()),
						"duration": maxf(0.0, lines[4].strip_edges().to_float()),
						"controls": true,
						"updated_msec": Time.get_ticks_msec(),
					}
	# Secondary fallback: AppleScript querying ONLY already-running Music or Spotify.
	var script := """
set tabChar to ASCII character 9
if application "Spotify" is running then
	tell application "Spotify"
		set st to player state as string
		if st is "playing" or st is "paused" then
			return "Spotify" & tabChar & st & tabChar & (name of current track) & tabChar & (artist of current track) & tabChar & (player position as string) & tabChar & ((duration of current track) / 1000.0 as string) & tabChar & (album of current track)
		end if
	end tell
end if
if application "Music" is running then
	tell application "Music"
		set st to player state as string
		if st is "playing" or st is "paused" then
			return "Music" & tabChar & st & tabChar & (name of current track) & tabChar & (artist of current track) & tabChar & (player position as string) & tabChar & (duration of current track as string) & tabChar & (album of current track)
		end if
	end tell
end if
return ""
"""
	var out2: Array = []
	var code2 := OS.execute("/usr/bin/osascript", ["-e", script], out2, false)
	if code2 == 0 and not out2.is_empty():
		return parse_osascript_output(str(out2[0]))
	return _idle_snapshot()


func _execute_command(kind: String) -> void:
	if OS.get_name() != "macOS":
		return
	if not _nowplaying_bin.is_empty():
		var verb := "togglePlayPause" if kind == "play_pause" else ("next" if kind == "next" else "previous")
		var out: Array = []
		OS.execute(_nowplaying_bin, [verb], out, false)
		return
	var verb_as := "playpause" if kind == "play_pause" else ("next track" if kind == "next" else "previous track")
	var script := """
if application "Spotify" is running then
	tell application "Spotify" to %s
else if application "Music" is running then
	tell application "Music" to %s
end if
""" % [verb_as, verb_as]
	var out2: Array = []
	OS.execute("/usr/bin/osascript", ["-e", script], out2, false)

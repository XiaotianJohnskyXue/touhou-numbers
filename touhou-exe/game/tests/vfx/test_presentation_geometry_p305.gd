extends SceneTree
## No Main, UI tree, save file, or user data access. Run with an optional report path.
const GEOMETRY = preload("res://vfx/tn_projectile_visual_geometry.gd")
const STAGE = preload("res://vfx/tn_p28_stage.gd")
const AUDIO = preload("res://audio/tn_audio.gd")
var failures: Array[String] = []
var checks := 0
var point_checks := 0
var maximum_error := 0.0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition: failures.append(message)

func compare_points(actual: PackedVector2Array, expected: PackedVector2Array, center: Vector2) -> void:
	check(actual.size() == expected.size(), "Polygon point count changed")
	for i: int in mini(actual.size(), expected.size()):
		var error := (center + actual[i]).distance_to(expected[i])
		maximum_error = maxf(maximum_error, error)
		point_checks += 1

# Frozen P0.30.4 equations provide the independent world-space reference.
func old_wing(center: Vector2, angle: float, offset: Vector2, radii: Vector2, height: float, bonus: bool) -> PackedVector2Array:
	var output := PackedVector2Array()
	for i: int in 24:
		var a: float = i * TAU / 24
		var point := (offset + Vector2(cos(a) * radii.x, sin(a) * radii.y)).rotated(angle) * (2.0 if bonus else 1.0)
		output.append(center + point * height)
	return output

func old_butterfly(row: Dictionary, height: float, bonus: bool) -> Array:
	var result: Array = []
	for side: int in [-1, 1]:
		for upper: bool in [true, false]:
			var offset := Vector2(side * (.032 if upper else .022), -.010 if upper else .018)
			var radii := Vector2(.014, .017) if upper else Vector2(.012, .010)
			for scale: float in [1.0, .77, .43]:
				result.append(old_wing(Vector2(612, 347), row.angle, offset, radii * scale, height, bonus))
	return result

func test_geometry(shapes: Array) -> void:
	var cache = GEOMETRY.new()
	for height: float in [640.0, 900.0]:
		for bonus: bool in [false, true]:
			for angle_index: int in 49:
				var angle: float = -PI + TAU * angle_index / 48
				var row := {"id": "butterfly", "kind": "butterfly", "angle": angle}
				var value: Dictionary = cache.geometry(row, height, bonus, shapes)
				var expected := old_butterfly(row, height, bonus)
				var ring_index := 0
				for wing: Dictionary in value.wings:
					for ring: PackedVector2Array in wing.rings:
						compare_points(ring, expected[ring_index], Vector2(612, 347))
						ring_index += 1
				row = {"id": "phoenix", "kind": "phoenix", "angle": angle}
				value = cache.geometry(row, height, bonus, shapes)
				var center := Vector2(910, 530)
				for shape_index: int in shapes.size():
					var expected_feather: PackedVector2Array = shapes[shape_index].points.duplicate()
					for i: int in expected_feather.size(): expected_feather[i] = center + expected_feather[i].rotated(angle) * height
					compare_points(value.feathers[shape_index].points, expected_feather, center)
					check(value.feathers[shape_index].color == shapes[shape_index].color, "Phoenix feather color changed")
				var forward := Vector2.UP.rotated(angle)
				var side := forward.orthogonal()
				var unit := height * .055
				var body := PackedVector2Array()
				for i: int in 24:
					var a: float = i * TAU / 24
					body.append(center - forward * unit * .12 + forward * cos(a) * unit * .48 + side * sin(a) * unit * .18)
				compare_points(value.body, body, center)
	check(maximum_error < .001, "Cached geometry moved by at least one thousandth of a pixel")

func test_lifecycle(shapes: Array) -> void:
	var cache = GEOMETRY.new()
	var row := {"id": "same", "kind": "butterfly", "angle": .7}
	cache.geometry(row, 640, true, shapes)
	for i: int in 1000: cache.geometry(row, 640, true, shapes)
	check(cache.builds == 1, "Stable projectiles rebuild geometry")
	row.angle = 1.2
	cache.geometry(row, 640, true, shapes)
	cache.geometry(row, 900, true, shapes)
	cache.geometry(row, 900, false, shapes)
	row.kind = "phoenix"
	cache.geometry(row, 900, false, shapes)
	check(cache.builds == 5 and cache.size() == 1, "Angle, size, bonus, or kind invalidation failed")
	for id: int in 100:
		cache.geometry({"id": str(id), "kind": "butterfly", "angle": 0.0}, 640, true, shapes)
		check(cache.size() <= GEOMETRY.MAX_ENTRIES, "Projectile cache exceeded hard limit")
	cache.retain([{"id": "99"}, {"id": "98"}])
	check(cache.size() == 2, "Expired/BOMB-cleared projectile geometry retained")
	cache.clear()
	check(cache.size() == 0, "Phase/session teardown retained geometry")

func test_stage_lifecycle(stage: Control, shapes: Array) -> void:
	var row := {"id": "live", "kind": "butterfly", "angle": .7}
	var snapshot := {"run": {"phaseId": "fate"}, "spell": {"fateCoins": {"active": true, "projectiles": [row]}}}
	stage.sync_snapshot(snapshot, Rect2(20, 10, 1200, 640))
	stage._projectile_geometry.geometry(row, 640, true, shapes)
	stage.sync_snapshot(snapshot, Rect2(20, 10, 1200, 640), true)
	check(stage._projectile_geometry.size() == 1, "Reduced motion snapshot discarded stable geometry")
	snapshot.spell.fateCoins.projectiles = []
	stage.sync_snapshot(snapshot, Rect2(20, 10, 1200, 640))
	check(stage._projectile_geometry.size() == 0, "Stage did not evict removed projectile")
	stage._projectile_geometry.geometry(row, 640, true, shapes)
	snapshot.spell.fateCoins.projectiles = [row]
	snapshot.run.phaseId = "next-phase"
	stage.sync_snapshot(snapshot, Rect2(20, 10, 1200, 640))
	check(stage._projectile_geometry.size() == 0, "Stage change retained previous geometry")
	stage._projectile_geometry.geometry(row, 640, true, shapes)
	stage.cancel_all()
	check(stage._projectile_geometry.size() == 0, "Stage cancellation retained geometry")

func test_audio() -> Dictionary:
	var player = AUDIO.new()
	var source := AudioStreamWAV.new()
	source.data = PackedByteArray([0, 0, 1, 0, 0, 0, 255, 255])
	source.loop_mode = AudioStreamWAV.LOOP_FORWARD
	var prepared: AudioStreamWAV = player._prepare_stream(source, false)
	check(source.loop_mode == AudioStreamWAV.LOOP_FORWARD and prepared.loop_mode == AudioStreamWAV.LOOP_DISABLED, "SFX preparation mutated source or left looping enabled")
	check(prepared != source, "SFX source was not isolated")
	for i: int in 1000: check(player._prepare_stream(source, false) == prepared, "Repeated SFX duplicated the prepared resource")
	check(prepared.instantiate_playback() != prepared.instantiate_playback(), "Sharing SFX stream shares playback state")
	check(player._prepare_stream(source, true) != player._prepare_stream(source, true), "Music entered the SFX cache")
	check(player._prepared_sfx.size() == 1, "Music grew the SFX cache")
	player.bind_assets(Callable())
	check(player._prepared_sfx.is_empty(), "Asset rebinding retained SFX cache")
	check(player._prepare_stream(source, false) != prepared, "Asset rebinding reused stale SFX")
	for i: int in 100:
		player._prepare_stream(AudioStreamWAV.new(), false)
		check(player._prepared_sfx.size() <= AUDIO.SFX_STREAM_CACHE_LIMIT, "SFX cache exceeded hard limit")
	player.stop_all()
	check(player._prepared_sfx.is_empty(), "stop_all retained SFX cache")
	player.set_playback_paused(true)
	check(player._effective_paused, "Explicit pause did not update effective state")
	player._sync_pause()
	check(player._effective_paused, "Stable pause changed effective state")
	player.set_playback_paused(false)
	check(not player._effective_paused, "Resume did not update effective state")
	player._prepare_stream(source, false)
	var started := Time.get_ticks_usec()
	for i: int in 10000:
		var duplicate: AudioStreamWAV = source.duplicate()
		duplicate.loop_mode = AudioStreamWAV.LOOP_DISABLED
	var old_us := Time.get_ticks_usec() - started
	started = Time.get_ticks_usec()
	for i: int in 10000: player._prepare_stream(source, false)
	var cached_us := Time.get_ticks_usec() - started
	player.free()
	return {"calls": 10000, "oldUs": old_us, "cachedUs": cached_us, "speedup": float(old_us) / maxf(1, cached_us)}

func benchmark(shapes: Array) -> Dictionary:
	var row := {"id": "bench", "kind": "butterfly", "angle": 1.7}
	var cache = GEOMETRY.new()
	cache.geometry(row, 900, true, shapes)
	var old_samples: Array[int] = []
	var cached_samples: Array[int] = []
	for sample: int in 5:
		var started := Time.get_ticks_usec()
		for i: int in 2000: old_butterfly(row, 900, true)
		old_samples.append(Time.get_ticks_usec() - started)
		started = Time.get_ticks_usec()
		for i: int in 2000: cache.geometry(row, 900, true, shapes)
		cached_samples.append(Time.get_ticks_usec() - started)
	old_samples.sort()
	cached_samples.sort()
	check(cache.builds == 1, "Benchmark rebuilt stable geometry")
	return {"callsPerSample": 2000, "oldMedianUs": old_samples[2], "cachedMedianUs": cached_samples[2], "geometryOnlySpeedup": float(old_samples[2]) / maxf(1, cached_samples[2]), "oldWingPointsPerCall": 288, "cachedWingPointsPerCall": 0, "includesDrawing": false}

func _run() -> void:
	var stage = STAGE.new()
	stage._prepare_phoenix()
	var shapes: Array = stage._phoenix_shapes
	test_geometry(shapes)
	test_lifecycle(shapes)
	test_stage_lifecycle(stage, shapes)
	var audio: Dictionary = test_audio()
	var timing: Dictionary = benchmark(shapes)
	stage.free()
	var report := {"passed": failures.is_empty(), "checks": checks, "pointChecks": point_checks, "maxPixelError": maximum_error, "failures": failures, "geometryBenchmark": timing, "audioBenchmark": audio}
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		var file := FileAccess.open(args[0], FileAccess.WRITE)
		if file != null: file.store_string(JSON.stringify(report, "\t") + "\n")
	print(JSON.stringify(report))
	quit(0 if failures.is_empty() else 1)

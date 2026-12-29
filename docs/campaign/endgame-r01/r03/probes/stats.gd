extends RefCounted
## Timing of the live viewport with the staged gameplay composition held still.

const WARMUP_FRAMES: int = 10
const WARMUP_USEC: int = 1000000
const SAMPLE_FRAMES: int = 30
const FRAME_BUDGET_MS: float = 16.67


static func measure(viewport: Viewport) -> Dictionary:
	var rid: RID = viewport.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var warmup_start: int = Time.get_ticks_usec()
	var warmup_frames: int = 0
	while warmup_frames < WARMUP_FRAMES or Time.get_ticks_usec() - warmup_start < WARMUP_USEC:
		await RenderingServer.frame_post_draw
		warmup_frames += 1
	var warmup_ms: float = (Time.get_ticks_usec() - warmup_start) / 1000.0
	var frame_ms: PackedFloat64Array = []
	var render_cpu_ms: PackedFloat64Array = []
	var render_gpu_ms: PackedFloat64Array = []
	var process_ms: PackedFloat64Array = []
	var draw_calls: PackedFloat64Array = []
	var slow_frames: int = 0
	var previous: int = Time.get_ticks_usec()
	for index: int in SAMPLE_FRAMES:
		await RenderingServer.frame_post_draw
		var now: int = Time.get_ticks_usec()
		var elapsed: float = (now - previous) / 1000.0
		previous = now
		frame_ms.append(elapsed)
		if elapsed > FRAME_BUDGET_MS:
			slow_frames += 1
		var cpu: float = RenderingServer.viewport_get_measured_render_time_cpu(rid)
		if is_finite(cpu) and cpu > 0.0:
			render_cpu_ms.append(cpu)
		var gpu: float = RenderingServer.viewport_get_measured_render_time_gpu(rid)
		if is_finite(gpu) and gpu > 0.0:
			render_gpu_ms.append(gpu)
		process_ms.append(1000.0 * Performance.get_monitor(Performance.TIME_PROCESS))
		draw_calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var total_ms: float = 0.0
	for elapsed: float in frame_ms:
		total_ms += elapsed
	return {
		"total_ms": total_ms, "fps_mean_via_total": 1000.0 * SAMPLE_FRAMES / total_ms,
		"raw_frame_ms": Array(frame_ms), "raw_draw_calls": Array(draw_calls),
		"raw_render_cpu_ms": Array(render_cpu_ms), "raw_render_gpu_ms": Array(render_gpu_ms),
		"one_percent_low": null, "one_percent_low_note": "fewer than 100 usable intervals",
		"warmup_frames": warmup_frames,
		"warmup_ms": snappedf(warmup_ms, 0.001),
		"sample_frames": SAMPLE_FRAMES,
		"frame_ms": _stats(frame_ms),
		"over_16_67_ms_frames": slow_frames,
		"over_16_67_ms_pct": snappedf(100.0 * slow_frames / SAMPLE_FRAMES, 0.001),
		"viewport_render_cpu_ms": _stats(render_cpu_ms),
		"viewport_render_gpu_ms": _stats(render_gpu_ms),
		"main_loop_process_ms": _stats(process_ms),
		"total_draw_calls": _stats(draw_calls),
	}


static func _stats(values: PackedFloat64Array) -> Dictionary:
	var count: int = values.size()
	if count == 0:
		return {"samples": 0, "median": null, "p95": null, "p99": null, "max": null}
	values.sort()
	@warning_ignore("integer_division")
	var middle: int = count / 2
	var median: float = values[middle] if count % 2 else (values[middle - 1] + values[middle]) * 0.5
	return {
		"samples": count,
		"median": snappedf(median, 0.001),
		"p95": snappedf(values[ceili(count * 0.95) - 1], 0.001),
		"p99": snappedf(values[ceili(count * 0.99) - 1], 0.001),
		"max": snappedf(values[count - 1], 0.001),
	}

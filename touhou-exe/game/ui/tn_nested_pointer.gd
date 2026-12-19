extends RefCounted
## Windows visible mouse coordinates live on the native client-pixel grid.
## Keep this anchor separate from the continuous gameplay cursor: rounding a
## warp must never become physical movement on its next WM_MOUSEMOVE packet.
var ready := false
var anchor := Vector2i.ZERO

func reset() -> void:
	ready = false
	anchor = Vector2i.ZERO

static func native_pixel(viewport_point: Vector2, viewport_to_window: Transform2D) -> Vector2i:
	# Input events are already integer pixels before Godot's inverse viewport
	# transform. Round only to recover that grid after floating-point inversion;
	# one physical pixel remains one pixel at every viewport/UI scale.
	return Vector2i((viewport_to_window * viewport_point).round())

func begin(viewport_point: Vector2, viewport_to_window: Transform2D) -> void:
	anchor = native_pixel(viewport_point, viewport_to_window)
	ready = true

func motion(viewport_point: Vector2, world_to_viewport: Transform2D, viewport_to_window: Transform2D) -> Vector2:
	var pixel := native_pixel(viewport_point, viewport_to_window)
	if not ready:
		anchor = pixel
		ready = true
		return Vector2.ZERO
	var delta := pixel - anchor
	anchor = pixel
	# Ignore event.relative: Windows includes the preceding SetCursorPos jump
	# there, possibly coalesced with real movement. No pending-echo flag swallows
	# the first real movement after a warp, including a one-pixel movement.
	return (viewport_to_window * world_to_viewport).affine_inverse().basis_xform(Vector2(delta))

func settle(controlled_viewport: Vector2, viewport_to_window: Transform2D) -> Dictionary:
	var pixel := native_pixel(controlled_viewport, viewport_to_window)
	var needed := not ready or pixel != anchor
	anchor = pixel
	ready = true
	# Send this exact integer to Input.warp_mouse, bypassing a second viewport
	# float transform/truncation. The displayed logical point keeps its fraction.
	return {"needed":needed,"pixel":pixel}

class_name MovementMath
extends RefCounted
## Pure, testable math helpers for camera-relative player movement. No node/scene access.

## Converts a raw 2D input vector (x = left/right, y = up/down) into a camera-relative,
## ground-plane (XZ) unit-or-less direction, using only the camera's yaw (Y rotation).
static func camera_relative_direction(raw_input: Vector2, camera_yaw_rad: float) -> Vector3:
	if raw_input == Vector2.ZERO:
		return Vector3.ZERO
	var forward: Vector3 = Vector3(-sin(camera_yaw_rad), 0.0, -cos(camera_yaw_rad))
	var right: Vector3 = Vector3(cos(camera_yaw_rad), 0.0, -sin(camera_yaw_rad))
	var direction: Vector3 = right * raw_input.x + forward * -raw_input.y
	if direction.length() > 1.0:
		direction = direction.normalized()
	return direction

## Zeroes an analog input vector when its magnitude is below the dead zone, otherwise
## rescales it so the output ramps from 0 at the dead zone edge up to 1 at full deflection.
static func apply_deadzone(raw_input: Vector2, deadzone: float) -> Vector2:
	var magnitude: float = raw_input.length()
	if magnitude <= deadzone:
		return Vector2.ZERO
	var scaled_magnitude: float = (magnitude - deadzone) / (1.0 - deadzone)
	scaled_magnitude = clampf(scaled_magnitude, 0.0, 1.0)
	return raw_input.normalized() * scaled_magnitude

## Blends a current velocity toward a target velocity using acceleration when speeding up
## and deceleration when slowing down or reversing, scaled by delta time.
static func approach_velocity(current: Vector3, target: Vector3, acceleration: float, deceleration: float, delta: float) -> Vector3:
	var rate: float = acceleration if target.length() > current.length() else deceleration
	return current.move_toward(target, rate * delta)

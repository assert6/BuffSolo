class_name PrototypeSettings
extends Resource
## 操作原型调参；战斗数值和正式成长体系尚未接入。

@export_range(2.0, 8.0, 0.1) var move_speed: float = 5.0
@export_range(5.0, 80.0, 1.0) var acceleration: float = 32.0
@export_range(5.0, 100.0, 1.0) var deceleration: float = 48.0
@export_range(0.0, 0.35, 0.01) var joystick_deadzone: float = 0.15
@export_range(56.0, 100.0, 1.0) var joystick_radius: float = 78.0
@export_range(10.0, 26.0, 0.5) var camera_size: float = 12.0
@export_range(20.0, 45.0, 1.0) var camera_fov_degrees: float = 30.0
@export_range(0.0, 70.0, 1.0) var camera_azimuth_degrees: float = 50.0
@export_range(25.0, 60.0, 1.0) var camera_elevation_degrees: float = 45.0
@export_range(2.0, 16.0, 0.5) var camera_follow: float = 8.0
@export_range(0.2, 0.8, 0.01) var player_radius: float = 0.4

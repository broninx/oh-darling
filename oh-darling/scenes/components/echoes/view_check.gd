# ==============================================================================
#  VIEW CHECK  (helper for EchoSpot and DistortionAnomaly)
# ==============================================================================
#  TASK
#    Answer one question for the Staging Rule: "can the camera see this?"
#      - Not one point: the centre and the 8 corners of the box around the
#        meshes of a node. A part of it on screen is enough.
#      - Not through walls: a ray goes from the camera to each point. If a
#        collision is in between, that point is hidden.
#
#  HOW TO USE
#    var points: PackedVector3Array = ViewCheck.points_of(node)   # once
#    if ViewCheck.can_see(camera, points): ...                     # each frame
#
#  RULES
#    - Static functions only. No state, no signals.
#    - It works with the orthogonal camera of the game and with a normal one.
#    - The rays see the collision of the level, the player too: a player in
#      front of an object hides it.
#    - Echoes must have no collision, or they would hide themselves.
# ==============================================================================
class_name ViewCheck
extends RefCounted
## "Can the camera see this?": the centre and the corners of a node, in the frame and not behind a wall.

## A ray stops this far before the point, so the object under the point does not hide it.
const WALL_MARGIN: float = 0.15


## The points to check for node: its position, and the centre and 8 corners of the box
## around its meshes (global). Call it once: the box does not follow later moves.
static func points_of(node: Node3D) -> PackedVector3Array:
	var points: PackedVector3Array = [node.global_position]
	var box: AABB = global_box(node)
	if box.size == Vector3.ZERO:
		return points
	points.append(box.get_center())
	for i: int in 8:
		points.append(box.get_endpoint(i))
	return points


## The box around all the meshes (VisualInstance3D) of node and its children, in global space.
static func global_box(node: Node3D) -> AABB:
	var box: AABB = AABB()
	var found: bool = false
	var visuals: Array[Node] = node.find_children("*", "VisualInstance3D", true, false)
	if node is VisualInstance3D:
		visuals.append(node)
	for child: Node in visuals:
		var visual: VisualInstance3D = child as VisualInstance3D
		var part: AABB = visual.global_transform * visual.get_aabb()
		box = part if not found else box.merge(part)
		found = true
	return box


## True if the camera sees at least one point: inside the frame, and no collision in between.
static func can_see(camera: Camera3D, points: PackedVector3Array) -> bool:
	if camera == null or not camera.is_inside_tree():
		return false
	var space: PhysicsDirectSpaceState3D = camera.get_world_3d().direct_space_state
	for point: Vector3 in points:
		if not camera.is_position_in_frustum(point):
			continue
		var from: Vector3 = camera.project_ray_origin(camera.unproject_position(point))
		var distance: float = from.distance_to(point)
		if distance <= WALL_MARGIN:
			return true
		var to: Vector3 = from.move_toward(point, distance - WALL_MARGIN)
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to)).is_empty():
			return true
	return false

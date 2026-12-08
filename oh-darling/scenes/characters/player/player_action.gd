class_name PlayerAction
extends RefCounted
## One step of the player's action queue (the click walk, player.gd).
## The player does the actions in order: for example "walk near the object",
## then "use the object".

enum Kind {
	MOVE,      ## Walk to "target". Done when the player is within "stop_distance".
	INTERACT,  ## Use "interaction" (with all its rules: state, blocks, range).
}

var kind: Kind = Kind.MOVE
## MOVE: the world point to walk to.
var target: Vector3 = Vector3.ZERO
## MOVE: the player stops this near the target (flat distance, metres).
var stop_distance: float = 0.0
## INTERACT: the object to use.
var interaction: InteractionComponent


static func move(to: Vector3, stop: float) -> PlayerAction:
	var action := PlayerAction.new()
	action.kind = Kind.MOVE
	action.target = to
	action.stop_distance = stop
	return action


static func interact(with: InteractionComponent) -> PlayerAction:
	var action := PlayerAction.new()
	action.kind = Kind.INTERACT
	action.interaction = with
	return action

class_name Rock
extends CharacterBody3D
## Only moves while Turing drags it. Its collision mask keeps it out of rock barriers.


## Moves the rock and returns the velocity it really managed, so Turing can match it.
func drag(wanted: Vector3) -> Vector3:
	velocity = wanted
	move_and_slide()
	return get_real_velocity()

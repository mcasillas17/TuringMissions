extends RefCounted


func _farm(t) -> Farm:
	var farm: Farm = load("res://game/farm.tscn").instantiate()
	t.add(farm)
	return farm


func _drawing(farm: Farm, ending: String) -> Sprite3D:
	for sprite: Sprite3D in farm.get_tree().get_nodes_in_group("cover"):
		if farm.is_ancestor_of(sprite) and sprite.texture.resource_path.ends_with(ending):
			return sprite
	return null


func _stand(t, farm: Farm, spot: Vector3) -> void:
	farm.turing.position = spot
	farm.turing.reset_physics_interpolation()
	farm.camera.follow(farm.turing)
	await t.seconds(1.0)


func test_things_in_front_of_turing_turn_see_through(t) -> void:
	var farm := _farm(t)
	for case: Array in [["cottage.png", Farm.COTTAGE + Vector3(0, 0, -2.5)], ["jacaranda.png", Farm.TREE + Vector3(0, 0, -1.6)]]:
		var drawing := _drawing(farm, case[0])
		await _stand(t, farm, Vector3(1, 0, 0))
		t.check(SeeThrough.opacity(drawing) == 1.0, "%s solid at first" % case[0])
		await _stand(t, farm, case[1])
		t.check(SeeThrough.opacity(drawing) < 0.5, "%s lets you see him: %.2f" % [case[0], SeeThrough.opacity(drawing)])
		await _stand(t, farm, Vector3(1, 0, 0))
		t.check(SeeThrough.opacity(drawing) == 1.0, "%s solid again" % case[0])


func test_nothing_fades_without_need(t) -> void:
	var farm := _farm(t)
	var cottage := _drawing(farm, "cottage.png")
	await _stand(t, farm, Farm.WAKE_SPOT)
	t.check(SeeThrough.opacity(cottage) == 1.0, "in front of the cottage")
	# Inside the drawing's box, but beside the trunk with only air in front of him.
	await _stand(t, farm, Farm.TREE + Vector3(1.6, 0, -0.5))
	t.check(SeeThrough.opacity(_drawing(farm, "jacaranda.png")) == 1.0, "under the branches")


func test_fades_softly(t) -> void:
	var farm := _farm(t)
	var cottage := _drawing(farm, "cottage.png")
	await _stand(t, farm, Farm.WAKE_SPOT)
	farm.turing.position = Farm.COTTAGE + Vector3(0, 0, -2.5)
	var last := 1.0
	for tick in 60:
		await t.physics_frame
		var now := SeeThrough.opacity(cottage)
		t.check(absf(now - last) < 0.1, "jumped from %.2f to %.2f" % [last, now])
		last = now
	t.check(last < 0.5, "faded: %.2f" % last)

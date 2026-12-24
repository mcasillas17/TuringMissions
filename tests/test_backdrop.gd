extends RefCounted

const NEAR_TO_FAR := ["07-orchard", "06-pines", "05-foothills", "04-snow-peaks", "03-far-ridge", "01-sky"]


func _backdrop(t) -> Array:
	var camera := Camera3D.new()
	t.add(camera)
	camera.make_current()
	var backdrop := Backdrop.new()
	t.add(backdrop)
	return [camera, backdrop]


## Where a layer sits across the view.
func _across(camera: Camera3D, backdrop: Backdrop, layer: String) -> float:
	return backdrop.get_node(layer).global_position.x - camera.global_position.x


func test_nearer_layers_slide_past_faster(t) -> void:
	var pair := _backdrop(t)
	await t.seconds(0.1)
	var before := NEAR_TO_FAR.map(func(layer: String) -> float: return _across(pair[0], pair[1], layer))
	pair[0].position.x += 5.0
	await t.seconds(0.1)
	var last := INF
	for i in NEAR_TO_FAR.size():
		var slid := absf(wrapf(_across(pair[0], pair[1], NEAR_TO_FAR[i]) - before[i], -60.0, 60.0))
		t.check(slid < last, "%s slid %.2f, the layer in front %.2f" % [NEAR_TO_FAR[i], slid, last])
		last = slid
	t.check(last < 0.01, "the sky stays put: %.2f" % last)


func test_clouds_drift_while_standing_still(t) -> void:
	var pair := _backdrop(t)
	await t.seconds(0.1)
	var cloud := _across(pair[0], pair[1], "02-cloud-01")
	var peaks := _across(pair[0], pair[1], "04-snow-peaks")
	await t.seconds(2.0)
	t.check(absf(_across(pair[0], pair[1], "02-cloud-01") - cloud) > 0.3, "cloud drifted")
	t.check(is_equal_approx(_across(pair[0], pair[1], "04-snow-peaks"), peaks), "mountains did not")


func test_layers_never_run_out(t) -> void:
	var pair := _backdrop(t)
	for x: float in [-700.0, -61.0, 0.0, 119.0, 700.0]:
		pair[0].position.x = x
		await t.seconds(0.1)
		for layer: String in NEAR_TO_FAR:
			var left := INF
			var right := -INF
			for piece: Sprite3D in pair[1].get_node(layer).get_children():
				var half := piece.texture.get_width() * piece.pixel_size / 2.0
				left = minf(left, piece.global_position.x - half - x)
				right = maxf(right, piece.global_position.x + half - x)
			t.check(left < -100.0 and right > 100.0, "%s covers %.0f to %.0f at %.0f" % [layer, left, right, x])

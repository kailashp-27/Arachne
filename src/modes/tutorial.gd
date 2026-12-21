class_name TutorialMode
extends ArachneMode

const START := Vector3(-272, 92, 272)
const PADS := [Vector3(-272, 90, 272), Vector3(-232, 90, 272), Vector3(-192, 90, 272)]
const STEPS := [
 "Move with WASD or ARROWS. Walk at least 4 metres on the starting terrace.",
 "Press SPACE to jump. Mouse movement turns your view; it does not jump.",
 "Aim up at the gold crossbar. Hold LEFT MOUSE to attach silk. Mint means ready.",
 "Keep silk attached. Jump if grounded, then steer with WASD or ARROWS to travel 5 metres in the air.",
 "Keep silk attached and hold SHIFT to shorten it by 2 metres. SHIFT reels; it does not release.",
 "Let go of LEFT MOUSE while airborne. Your momentum carries you onward.",
 "Aim at another gold crossbar and hold LEFT MOUSE again. Link a second, different anchor.",
 "Release silk, then press E for an upward recovery. It recharges on landing.",
 "Land on the final terrace, near the golden beacon. Slow down and touch down safely.",
]
var stage: int = 0
var guided: bool = true
var beacon: Node3D
var reel_time: float = 0.0
var stage_origin := Vector3.ZERO
var first_anchor := Vector3.ZERO
var initial_rope: float = 0.0
var practice_anchors: PackedVector3Array = []
var reset_clock: float = 0.0

func start(context: Dictionary) -> void:
 super.start(context)
 guided = context.get("guided", true)
 title = "THE SWING GARDEN"
 _build_garden()
 player.teleport(START, -PI * 0.5)
 stage_origin = START
 beacon = make_beacon(PADS[2] + Vector3.UP * 1.5, "LAND HERE")
 pins = [START, PADS[1], PADS[2]]
 _refresh()

func _solid(size: Vector3, at: Vector3, material: Material) -> void:
 SilkGeometry.box(self, size, at, material)
 var body := StaticBody3D.new()
 body.collision_layer = 1
 body.collision_mask = 0
 add_child(body)
 var collider := CollisionShape3D.new()
 var shape := BoxShape3D.new()
 shape.size = size
 collider.shape = shape
 collider.position = at
 body.add_child(collider)

func _build_garden() -> void:
 var stone := SilkGeometry.material(Color("748c93"))
 var gold := SilkGeometry.material(Color("f2ce91"), 0.7, true)
 for index in PADS.size():
  var at: Vector3 = PADS[index]
  _solid(Vector3(24, 2, 24), at - Vector3.UP, stone)
  for side: float in [-1.0, 1.0]:
   _solid(Vector3(0.6, 18, 0.6), at + Vector3(0, 9, side * 10), stone)
  _solid(Vector3(0.8, 0.8, 21), at + Vector3.UP * 18, gold)
  var anchor: Vector3 = at + Vector3.UP * 18
  practice_anchors.append(anchor)
  city.anchors.append(anchor)
  var sign := Label3D.new()
  sign.text = ["01 · TAKE FLIGHT", "02 · LINK THE ARC", "03 · SOFT LANDING"][index]
  sign.position = at + Vector3(0, 3, -10)
  sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
  sign.font_size = 36
  sign.pixel_size = 0.008
  add_child(sign)
  for stripe in 5:
   SilkGeometry.box(self, Vector3(0.15, 0.04, 20), at + Vector3(stripe * 4 - 8, 0.03, 0), gold)

func _refresh() -> void:
 objective = STEPS[stage] if guided else "Practice freely between the three terraces. ESC opens the pause menu."
 if bool(profile.settings.grapple_toggle):
  objective = objective.replace("Hold LEFT MOUSE", "Click LEFT MOUSE").replace("hold LEFT MOUSE again", "click LEFT MOUSE again").replace("Let go of LEFT MOUSE", "Click LEFT MOUSE again").replace("Release silk", "Click LEFT MOUSE to release silk")
 status = "LESSON %02d / %02d" % [stage + 1, STEPS.size()] if guided else "NO TIMER · SAFE RESETS"
 hint = "WASD / ARROWS move · SPACE jump · LMB silk · SHIFT reel · E recovery · ESC pause"
 target = practice_anchors[1] if stage < 6 else practice_anchors[2] if stage < 8 else PADS[2] + Vector3.UP
 has_target = true
 meter_label = "PRACTICE PROGRESS" if guided else ""
 meter = float(stage) / STEPS.size() if guided else -1.0

func _advance() -> void:
 stage += 1
 stage_origin = player.global_position
 initial_rope = player.rope_length
 sound_requested.emit("ring")
 notice.emit("Well done. " + STEPS[stage])
 _refresh()

func on_silk_event(kind: String) -> void:
 if done or not guided:
  return
 if stage == 1 and kind == "jump":
  _advance()
 elif stage == 2 and kind == "attach":
  first_anchor = player.anchor
  _advance()
 elif stage == 5 and kind == "release" and not player.is_on_floor():
  _advance()
 elif stage == 6 and kind == "attach" and player.anchor.distance_to(first_anchor) > 10:
  _advance()
 elif stage == 7 and kind == "recover" and not player.attached:
  _advance()

func physics_update(delta: float) -> void:
 if done:
  return
 reset_clock = maxf(0, reset_clock - delta)
 if player.global_position.y < 80 and reset_clock <= 0:
  recover_boundary()
  return
 if not guided:
  return
 if stage == 0 and Vector2(player.global_position.x - START.x, player.global_position.z - START.z).length() >= 4:
  _advance()
 elif stage == 3 and player.attached and not player.is_on_floor() and Vector2(player.global_position.x - stage_origin.x, player.global_position.z - stage_origin.z).length() >= 5:
  _advance()
 elif stage == 4 and player.attached and Input.is_action_pressed("reel_in") and player.rope_length <= initial_rope - 2:
  _advance()
 elif stage == 8 and player.is_on_floor() and player.global_position.distance_to(PADS[2] + Vector3.UP) < 10:
  profile.data.tutorial = true
  profile.save_progress()
  finish({"success": true, "title": "You have found your thread", "detail": "Movement, jumping, casting, swinging, reeling, releasing, linking, recovery and landing complete. Return to the garden any time.", "score": "NINE LESSONS WOVEN"})

func recover_boundary() -> void:
 var at: Vector3 = START if stage < 6 else PADS[1] + Vector3.UP * 2
 player.teleport(at, -PI * 0.5)
 stage_origin = at
 if guided and stage in [3, 4, 5]:
  stage = 2
 if guided and stage == 7:
  stage = 6
 reset_clock = 1
 _refresh()
 notice.emit("Safe reset. No penalty. Aim up at a crossbar and try again.")

func stop() -> void:
 super.stop()
 for anchor: Vector3 in practice_anchors:
  var index := city.anchors.find(anchor)
  if index >= 0:
   city.anchors.remove_at(index)

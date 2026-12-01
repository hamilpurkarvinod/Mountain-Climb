extends Node

var motor: AudioStreamPlayer
var cue: AudioStreamPlayer
var chime: AudioStreamWAV

func _ready() -> void:
	motor = AudioStreamPlayer.new()
	cue = AudioStreamPlayer.new()
	add_child(motor)
	add_child(cue)
	motor.stream = tone(0.4, 45, true)
	chime = tone(0.23, 660, false)

func set_level(fraction: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(fraction, 0.001)))
	AudioServer.set_bus_mute(0, fraction == 0)

func drive(speed: float, throttle: float, running: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if running and not motor.playing:
		motor.play()
	elif not running and motor.playing:
		motor.stop()
	motor.pitch_scale = 0.69 + minf(speed * 0.06 + throttle * 0.18, 1.25)
	motor.volume_db = -28 + throttle * 10

func signal_tone(pitch: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	cue.stream = chime
	cue.pitch_scale = pitch
	cue.volume_db = -14
	cue.play()

func tone(duration: float, frequency: float, looping: bool) -> AudioStreamWAV:
	var sample := AudioStreamWAV.new()
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate = 22050
	var frames := int(duration * sample.mix_rate)
	var bytes := PackedByteArray()
	bytes.resize(frames * 2)
	for i in range(frames):
		var phase := TAU * frequency * i / sample.mix_rate
		var envelope := 1.0 if looping else minf(i / 160.0, 1.0) * pow(1.0 - float(i) / frames, 2.0)
		var wave := (sin(phase) + 0.36 * sin(phase * 2) + 0.15 * sin(phase * 3)) / 1.51
		bytes.encode_s16(i * 2, int(19600 * wave * envelope))
	sample.data = bytes
	if looping:
		sample.loop_mode = AudioStreamWAV.LOOP_FORWARD
		sample.loop_end = frames
	return sample

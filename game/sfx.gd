extends Node

const SETS := {
	slam = {files = ["slam_1", "slam_2"], db = 1.0}, step = {files = ["step_1", "step_2"], db = -9.0},
	land = {files = ["land"], db = 3.0}, cut = {files = ["cut_1", "cut_2"], db = 2.0}, smash = {files = ["smash"], db = 3.0},
	ground = {files = ["ground"], db = -3.0}, charge = {files = ["charge"], db = -12.0}, stoke = {files = ["charge"], db = -9.0}, charged = {files = ["charged"], db = -5.0},
	glint = {files = ["glint"], db = -4.0}, whistle = {files = ["whistle"], db = -13.0}, crumble = {files = ["crumble"], db = -2.0}, scrape = {files = ["scrape"], db = -5.0},
	heavy = {files = ["heavy"], db = 3.0}, shatter = {files = ["break"], db = 1.0}, finisher = {files = ["finisher"], db = 2.0},
	groan = {files = ["groan"], db = -10.0}, roar = {files = ["roar"], db = -1.0},
	swing = {files = ["swing_1", "swing_2"], db = -7.0}, swing_heavy = {files = ["swing_heavy"], db = -9.0},
	gun = {files = ["gun_1", "gun_2"], db = 0.0}, dry = {files = ["select"], db = -8.0, pitch = 2.4}, thud = {files = ["thud"], db = -4.0}, dash = {files = ["dash"], db = -12.0},
	run = {files = ["run_1", "run_2", "run_3"], db = -17.0}, hurt = {files = ["hurt"], db = 0.0},
	rock = {files = ["rock"], db = -7.0},
	beam = {files = ["beam"], db = 0.0}, erupt = {files = ["erupt"], db = 0.0}, heart = {files = ["heart"], db = 4.0}, arrow = {files = ["arrow"], db = 0.0},
	toll = {files = ["toll"], db = 6.0}, last = {files = ["last"], db = 3.0}, fallen = {files = ["fallen"], db = 5.0}, wail = {files = ["wail"], db = -3.0},
	steam = {files = ["steam"], db = 2.0}, wreck = {files = ["wreck"], db = 3.0},
	hiss = {files = ["steam"], db = -9.0, pitch = 1.7}, bite = {files = ["smash"], db = -2.0, pitch = 1.35}, splash = {files = ["erupt"], db = 1.0, pitch = 0.7},
	spit = {files = ["whistle"], db = -9.0, pitch = 0.6}, cry = {files = ["roar"], db = -4.0, pitch = 1.6},
	zap = {files = ["shot_1", "shot_2"], db = 1.0, pitch = 0.55}, frost = {files = ["break"], db = -3.0, pitch = 1.5},
	horn = {files = ["horn"], db = 5.0}, hum = {files = ["hum"], db = -4.0},
	perfect = {files = ["perfect"], db = -7.0}, select = {files = ["select"], db = -6.0},
}

var _players := {}
var _music: AudioStreamPlayer


func _ready() -> void:
	_add_bus("Hits")
	_add_bus("Music")
	var room := AudioEffectReverb.new()
	room.room_size = 0.55
	room.wet = 0.13
	room.dry = 1.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Hits"), room)
	var duck := AudioEffectCompressor.new()
	duck.threshold = 0.0
	duck.ratio = 2.0
	duck.attack_us = 200.0
	duck.release_ms = 260.0
	duck.sidechain = "Hits"
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Music"), duck)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Hits"), -12.0)
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	for title: String in SETS:
		var pool := AudioStreamRandomizer.new()
		pool.random_pitch = 1.08
		for file: String in SETS[title].files:
			pool.add_stream(-1, load("res://assets/audio/%s.wav" % file))
		_players[title] = _add_player(pool, SETS[title].db, "Hits")
		_players[title].pitch_scale = SETS[title].get("pitch", 1.0)
	var song: AudioStreamWAV = load("res://assets/audio/music.wav")
	song.loop_mode = AudioStreamWAV.LOOP_FORWARD
	song.loop_end = int(song.get_length() * song.mix_rate)
	_music = _add_player(song, -15.0, "Music")


func play(title: String) -> void:
	_players[title].play()


func stop(title: String) -> void:
	_players[title].stop()


func music(on: bool, pace := 1.0) -> void:
	_music.pitch_scale = pace
	if on and not _music.playing:
		_music.play()
	elif not on:
		_music.stop()


func _add_player(stream: AudioStream, volume: float, bus: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume
	player.bus = bus
	player.max_polyphony = 5
	add_child(player)
	return player


func _add_bus(title: String) -> void:
	if AudioServer.get_bus_index(title) < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, title)

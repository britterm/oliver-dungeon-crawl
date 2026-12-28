extends Node
## Original retro Foley. Each cue layers pitched transients with filtered noise,
## rendered once on load. No streaming file access inside the simulation.
const TRACKS = [
	preload("res://assets/lantern.mp3"), preload("res://assets/grotto.mp3"),
	preload("res://assets/ember.mp3"), preload("res://assets/crown.mp3")
]
# Attack frequency, tail frequency, duration, noise, overtone.
const CUES = {
	"menu":[620,920,0.095,0.01,0.16], "back":[460,240,0.09,0.01,0.11],
	"knight":[450,65,0.18,0.62,0.16], "berserker":[160,35,0.28,0.59,0.28],
	"archer":[710,141,0.12,0.21,0.52], "mage":[880,255,0.21,0.07,0.43],
	"druid":[390,830,0.24,0.12,0.48], "tempest":[1800,115,0.19,0.28,0.47],
	"rogue":[660,80,0.11,0.52,0.26], "bard":[514,762,0.23,0.02,0.48],
	"paladin":[244,47,0.25,0.44,0.61], "frost":[1710,815,0.29,0.08,0.44],
	"alchemist":[246,750,0.16,0.35,0.4], "reaper":[780,58,0.32,0.64,0.49],
	"parry":[940,1720,0.35,0.12,0.76], "gate":[328,48,0.47,0.64,0.56],
	"special":[240,1520,0.52,0.21,0.66], "dodge":[350,42,0.22,0.90,0.0],
	"hit":[140,41,0.12,0.41,0.32], "hurt":[320,54,0.26,0.29,0.54],
	"coin":[1370,1560,0.19,0.007,0.35], "pickup":[750,1580,0.32,0.03,0.22],
	"chest":[182,610,0.27,0.38,0.39], "boss":[105,39,0.8,0.24,0.65],
	"potion":[380,976,0.34,0.08,0.65], "down":[280,60,0.21,0.16,0.42],
	"key":[880,1740,0.64,0.02,0.52], "foe":[190,97,0.18,0.47,0.16]
}
var clips := {}
var tracks := []
var voices := []
var slot := 0
var current := -1
var prefs:Dictionary
var activated := false

func setup(options:Dictionary):
	prefs=options
	var rng := RandomNumberGenerator.new()
	rng.seed=211
	for name_ in CUES:
		var v:Array=CUES[name_]
		var wav=AudioStreamWAV.new()
		var pcm=PackedByteArray()
		var count:=int(v[2]*22050)
		pcm.resize(count*2)
		var phase:=0.0
		var noise:=0.0
		for i in count:
			var t:=float(i)/count
			phase+=TAU*lerpf(v[0],v[1],sqrt(t))/22050.0
			noise=lerpf(noise,rng.randf_range(-1,1),0.5)
			var tone:=sin(phase)+float(v[4])*sin(phase*2.03)
			var env:=minf(1.0,t*36.0)*pow(1.0-t,1.7)
			pcm.encode_s16(i*2,roundi(lerpf(tone,noise*1.7,v[3])*env*15400.0))
		wav.format=AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate=22050
		wav.data=pcm
		clips[name_]=wav
	for stream in TRACKS:
		var track=AudioStreamPlayer.new()
		track.stream=stream
		track.volume_db=-65
		add_child(track)
		tracks.append(track)
	for i in 12:
		var voice=AudioStreamPlayer.new()
		add_child(voice)
		voices.append(voice)

func play(id:String,pitch:float=1.0):
	if not activated or prefs.mute or prefs.effects<=0 or not id in clips: return
	var v=voices[slot]
	slot=(slot+1)%voices.size()
	v.stream=clips[id]
	v.volume_db=linear_to_db(0.37*prefs.effects/100.0)
	v.pitch_scale=pitch
	v.play()

func mix(delta:float,index:int,quiet:bool):
	if not activated: return
	current=index
	for i in tracks.size():
		var t=tracks[i]
		var target:float=0.56*prefs.music*0.01 if i==current and not prefs.mute else 0.0
		if quiet: target*=0.46
		if target>0 and not t.playing: t.play()
		var vol:=move_toward(db_to_linear(t.volume_db),target,delta*0.68)
		t.volume_db=linear_to_db(maxf(0.0001,vol))
		if vol<0.0002 and target==0 and t.playing: t.stop()

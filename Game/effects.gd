extends Node

# Short original sound effects in memory. No external assets.
var sounds={}
func _ready():
	var rng=RandomNumberGenerator.new()
	rng.seed=713
	for key in ["shot","boom","rivet","heat","knock","echo","hurt","click","switch","alarm","break"]:
		var wave=AudioStreamWAV.new()
		wave.format=AudioStreamWAV.FORMAT_16_BITS
		wave.mix_rate=22050
		var data=PackedByteArray()
		var count=12500 if key in ["boom","echo","alarm"] else 6000
		data.resize(2*count)
		var lp=0.0
		for i in range(count):
			var t=float(i)/22050.0
			var noise=rng.randf_range(-1,1)
			lp=lerpf(lp,noise,0.18)
			var sample=0.0
			match key:
				"shot": sample=noise*0.57+sin(t*620)*0.35
				"boom": sample=lp*2.1+sin(t*395)*0.45
				"rivet": sample=0.6*noise+0.33*sin(t*2600)
				"heat": sample=noise*0.47+sin(t*1110)*0.34
				"knock": sample=sin(t*1150)*0.76+lp
				"echo": sample=lp*0.77+sin(t*1010)*0.33+sin(t*1018)*0.22
				"hurt": sample=lp*1.3+sin(t*365)*0.6
				"switch": sample=sin(t*3500)*0.44+sin(t*3460)*0.29
				"alarm": sample=sin(t*1540)*0.47+sin(t*1580)*0.25
				"break": sample=0.7*lp+noise*0.3+sin(t*593)*0.36
				_: sample=noise*0.75*exp(-t*135)
			data.encode_s16(i*2,int(clampf(sample,-1,1)*27400*exp(-6.5*i/count)))
		wave.data=data
		sounds[key]=wave

func play(key,volume=-6.0):
	if get_child_count()>=14: return
	var sound=AudioStreamPlayer.new()
	add_child(sound)
	sound.volume_db=volume
	sound.stream=sounds[key]
	sound.finished.connect(sound.queue_free)
	sound.play()

extends RefCounted
## Electrical rundown and startup sounds made from original tones.

const RATE := 22_050
static var _streams: Dictionary = {}
static var _rack_impact: AudioStreamWAV


static func clip(startup: bool, orbital: bool) -> AudioStreamWAV:
	var key := Vector2i(int(startup),int(orbital))
	if _streams.has(key): return _streams[key]
	var duration := 0.78 if startup else (0.98 if orbital else 0.67)
	var samples := PackedByteArray()
	samples.resize(ceili(duration*RATE)*2)
	var base := 49.0 if orbital else 68.0
	for sample in samples.size()/2:
		var t := float(sample)/RATE
		var progress := t/duration
		var fade := minf(1.0,t*280.0)*(1.0-smoothstep(0.58,1.0,progress))
		var wave: float
		if startup:
			var strike := exp(-t*41.0)*(sin(TAU*521.0*t)+0.5*sin(TAU*860.0*t))
			var coil := sin(TAU*base*t)+0.45*sin(TAU*base*1.49*t)+0.19*sin(TAU*base*2.01*t)
			wave = 0.34*coil*exp(-t*4.0)+0.17*strike
		else:
			var phase := TAU*(base*3.4*t-base*1.46*t*progress)
			var flutter := 0.70+0.30*cos(TAU*(21.0-8.0*progress)*t)
			wave = (sin(phase)+0.21*sin(phase*2.03))*flutter*0.37
		samples.encode_s16(sample*2,roundi(wave*fade*32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = samples
	_streams[key] = stream
	return stream


static func rack_impact() -> AudioStreamWAV:
	if _rack_impact != null: return _rack_impact
	var samples := PackedByteArray()
	samples.resize(ceili(0.44*RATE)*2)
	for i in samples.size()/2:
		var t := float(i)/RATE
		var thump := sin(TAU*t*(96.0-70.0*t))*exp(-t*15.0)*0.55
		var iron := (sin(TAU*t*417.0)+0.44*sin(TAU*t*662.0))*exp(-t*42.0)*0.31
		var relay := maxf(0.0,t-0.075)
		var crackle := sin(TAU*(1100.0*relay+2450.0*relay*relay))*sin(TAU*49.0*relay)
		var charge := crackle*exp(-relay*20.0)*0.12
		samples.encode_s16(i*2,roundi((thump+iron+charge)*minf(1.0,t*800.0)*32767.0))
	_rack_impact = AudioStreamWAV.new()
	_rack_impact.format = AudioStreamWAV.FORMAT_16_BITS
	_rack_impact.mix_rate = RATE
	_rack_impact.data = samples
	return _rack_impact

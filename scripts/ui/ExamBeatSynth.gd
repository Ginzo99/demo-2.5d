class_name ExamBeatSynth
extends RefCounted
## Sintetiza la música del examen (bombo, caja, charles, bajo, melodía y arpegios que van entrando) y
## sus sonidos cuando no hay audio asignado. El compás encaja con la partitura del minijuego.

const MIX_RATE: int = 22050
## Progresión (nota MIDI raíz por compás): La menor, Fa, Do, Sol.
const ROOTS: PackedInt32Array = [45, 41, 48, 43]
const MELODY: PackedInt32Array = [12, 15, 19, 15, 17, 19, 22, 19]


static func build(bpm: float, bars: int, count_in_bars: int) -> AudioStreamWAV:
	var beat: float = 60.0 / bpm
	var total: int = int((float(bars) * 4.0 + 2.0) * beat * MIX_RATE)
	var mix: PackedFloat32Array = PackedFloat32Array()
	mix.resize(total)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	var kick: PackedFloat32Array = _kick()
	var snare: PackedFloat32Array = _noise_hit(rng, 0.16, 0.34, 190.0)
	var hat: PackedFloat32Array = _noise_hit(rng, 0.04, 0.12, 0.0)
	var click: PackedFloat32Array = _tone(84, 0.07, 0.35, 0.5)

	for bar: int in bars:
		var root: int = ROOTS[bar % ROOTS.size()]
		var bass: PackedFloat32Array = _tone(root - 12, beat * 0.45, 0.26, 0.5)
		for b: int in 4:
			var t: float = (float(bar) * 4.0 + float(b)) * beat
			if bar < count_in_bars:
				_add(mix, click, t)
				continue
			_add(mix, kick if b % 2 == 0 else snare, t)
			_add(mix, hat, t)
			_add(mix, hat, t + beat * 0.5)
			_add(mix, bass, t)
			_add(mix, bass, t + beat * 0.5)
			var step: int = bar * 4 + b
			_add(mix, _tone(root + MELODY[step % MELODY.size()], beat * 0.4, 0.1, 0.25), t)
			if bar % 2 == 1:
				_add(mix, _tone(root + MELODY[(step + 3) % MELODY.size()], beat * 0.3, 0.07, 0.25), t + beat * 0.5)
			# La canción crece: en el segundo tercio entran palmas y en el último, arpegios.
			var section: int = (bar - count_in_bars) * 3 / maxi(bars - count_in_bars, 1)
			if section >= 1 and b % 2 == 1:
				_add(mix, hat, t + beat * 0.25)
				_add(mix, hat, t + beat * 0.75)
			if section >= 2:
				for n: int in 4:
					_add(mix, _tone(root + 24 + [0, 3, 7, 12][n], beat * 0.2, 0.05, 0.125), t + beat * 0.25 * float(n))
	# Acorde final.
	var end: float = float(bars) * 4.0 * beat
	for note: int in [57, 60, 64, 69]:
		_add(mix, _tone(note, beat * 1.8, 0.1, 0.5), end)
	_add(mix, kick, end)

	return _to_wav(mix)


## Golpe corto y agudo para los aciertos.
static func blip(midi: int) -> AudioStreamWAV:
	var mix: PackedFloat32Array = _tone(midi, 0.09, 0.22, 0.25)
	return _to_wav(mix)


## Zumbido grave de fallo.
static func buzz() -> AudioStreamWAV:
	var mix: PackedFloat32Array = _tone(38, 0.18, 0.3, 0.5)
	_add(mix, _tone(39, 0.18, 0.25, 0.5), 0.0)
	return _to_wav(mix)


## Sellazo.
static func thud() -> AudioStreamWAV:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3
	var mix: PackedFloat32Array = _kick()
	_add(mix, _noise_hit(rng, 0.14, 0.5, 90.0), 0.0)
	return _to_wav(mix)


## Notas seguidas (racha, aprobado, suspenso).
static func arpeggio(notes: Array[int], step: float) -> AudioStreamWAV:
	var mix: PackedFloat32Array = PackedFloat32Array()
	mix.resize(int((float(notes.size()) * step + step * 2.0) * MIX_RATE))
	for i: int in notes.size():
		var length: float = step * (3.0 if i == notes.size() - 1 else 1.2)
		_add(mix, _tone(notes[i], length, 0.2, 0.25), float(i) * step)
	return _to_wav(mix)


static func _to_wav(mix: PackedFloat32Array) -> AudioStreamWAV:
	var data: PackedByteArray = PackedByteArray()
	data.resize(mix.size() * 2)
	for i: int in mix.size():
		data.encode_s16(i * 2, int(clampf(mix[i], -1.0, 1.0) * 30000.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.data = data
	return wav


static func _add(mix: PackedFloat32Array, sound: PackedFloat32Array, at: float) -> void:
	var start: int = int(at * MIX_RATE)
	var count: int = mini(sound.size(), mix.size() - start)
	for i: int in count:
		mix[start + i] += sound[i]


static func _kick() -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(int(0.18 * MIX_RATE))
	var phase: float = 0.0
	for i: int in out.size():
		var k: float = float(i) / float(out.size())
		phase += lerpf(140.0, 45.0, sqrt(k)) / MIX_RATE
		out[i] = sin(phase * TAU) * (1.0 - k) * (1.0 - k) * 0.8
	return out


static func _noise_hit(rng: RandomNumberGenerator, seconds: float, volume: float, body_hz: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(int(seconds * MIX_RATE))
	var previous: float = 0.0
	for i: int in out.size():
		var k: float = float(i) / float(out.size())
		var white: float = rng.randf_range(-1.0, 1.0)
		var high: float = white - previous
		previous = white
		var sample: float = high * 0.6
		if body_hz > 0.0:
			sample = white * 0.7 + sin(float(i) / MIX_RATE * body_hz * TAU) * 0.5
		out[i] = sample * volume * pow(1.0 - k, 2.0)
	return out


## Onda cuadrada (pulso `duty`) con ataque corto y caída: sonido chiptune.
static func _tone(midi: int, seconds: float, volume: float, duty: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(int(seconds * MIX_RATE))
	var step: float = 440.0 * pow(2.0, float(midi - 69) / 12.0) / MIX_RATE
	var phase: float = 0.0
	for i: int in out.size():
		var k: float = float(i) / float(out.size())
		phase = fposmod(phase + step, 1.0)
		var env: float = minf(float(i) / 90.0, 1.0) * (1.0 - k)
		out[i] = (1.0 if phase < duty else -1.0) * volume * env
	return out

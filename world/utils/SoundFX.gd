class_name SoundFX
extends Node

const SAMPLE_RATE := 22050.0

# 1. 효과음 프리셋 정의 (새 효과음 추가 시 여기에 한 줄만 추가)
const SFX_PRESETS := {
	"hit": { "freq_start": 240.0, "freq_end": 75.0, "duration": 0.10, "wave": "noise", "vol": 0.35 }, # 기본 타격음
	"skill": {
		"freq_start": 440.0,
		"freq_end": 880.0,
		"duration": 0.24,
		"wave": "saw",
		"vol": 0.30,
	}, # 액티브 스킬(Q)
	"arrow": {
		"freq_start": 680.0,
		"freq_end": 220.0,
		"duration": 0.12,
		"wave": "noise",
		"vol": 0.25,
	}, # 궁수 화살 발사
	"coin": {
		"freq_start": 980.0,
		"freq_end": 1320.0,
		"duration": 0.14,
		"wave": "sine",
		"vol": 0.25,
	}, # 상점 구매/골드 획득
	"levelup": {
		"freq_start": 523.0,
		"freq_end": 1046.0,
		"duration": 0.38,
		"wave": "square",
		"vol": 0.28,
	}, # 레벨업 팡파르
	"click": {
		"freq_start": 620.0,
		"freq_end": 620.0,
		"duration": 0.05,
		"wave": "sine",
		"vol": 0.20,
	}, # UI 버튼 클릭
}

var player: AudioStreamPlayer
var stream: AudioStreamGenerator


func _ready():
	stream = AudioStreamGenerator.new()
	stream.mix_rate = SAMPLE_RATE
	stream.buffer_length = 0.5

	player = AudioStreamPlayer.new()
	player.stream = stream
	add_child(player)


# --- [메인 호출 함수] 효과음 이름만 넘겨서 즉시 재생 ---
func play_sfx(sfx_name: String):
	var cfg: Dictionary = SFX_PRESETS.get(sfx_name, SFX_PRESETS["click"])
	_synthesize_and_play(cfg)


# 파형 데이터(사인파/사각파/톱니파/노이즈)를 실시간 생성하여 재생 버퍼에 채움
func _synthesize_and_play(cfg: Dictionary):
	if not player.playing:
		player.play()

	var playback := player.get_stream_playback() as AudioStreamGeneratorPlayback
	if playback == null:
		return

	playback.clear_buffer()

	var duration: float = cfg["duration"]
	var total_frames: int = int(SAMPLE_RATE * duration)
	var available: int = playback.get_frames_available()
	var frames_to_fill: int = mini(total_frames, available)

	var f_start: float = cfg["freq_start"]
	var f_end: float = cfg["freq_end"]
	var wave_type: String = cfg["wave"]
	var vol: float = cfg["vol"]
	var phase: float = 0.0

	for i in range(frames_to_fill):
		var progress: float = float(i) / float(maxi(frames_to_fill, 1))
		var current_freq: float = lerpf(f_start, f_end, progress)
		# 끝부분에서 자연스럽게 소리가 줄어드는 페이드 아웃(Envelope)
		var envelope: float = 1.0 - progress

		phase = fmod(phase + current_freq / SAMPLE_RATE, 1.0)
		var sample_val: float = _generate_wave(wave_type, phase) * envelope * vol
		playback.push_frame(Vector2(sample_val, sample_val))


# 파형 종류별 오디오 샘플 값(-1.0 ~ 1.0) 계산
func _generate_wave(wave_type: String, phase: float) -> float:
	match wave_type:
		"sine":
			return sin(phase * TAU)
		"square":
			return 1.0 if phase < 0.5 else -1.0
		"saw":
			return (phase * 2.0) - 1.0
		"noise":
			return randf_range(-1.0, 1.0)
	return 0.0

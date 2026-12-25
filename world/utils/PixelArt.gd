class_name PixelArt
extends RefCounted

# 1. 색상 팔레트 상수 (도트 찍을 때 문자 키로 색상 매핑)
const PALETTE := {
	".": Color(0, 0, 0, 0), # 투명 배경
	"K": Color(0.10, 0.10, 0.14), # 외곽선(검정)
	"S": Color(0.98, 0.80, 0.66), # 피부색
	"H": Color(0.24, 0.16, 0.12), # 갈색 머리
	"G": Color(0.95, 0.78, 0.22), # 금색 / 왕관 / 장식
	"B": Color(0.22, 0.45, 0.85), # 파란 갑옷/의상
	"R": Color(0.82, 0.24, 0.24), # 붉은 망토/눈/의상
	"W": Color(0.92, 0.94, 0.98), # 흰색 / 칼날 / 하이라이트
	"I": Color(0.55, 0.60, 0.68), # 강철 / 무기 회색
	"Y": Color(0.45, 0.68, 0.28), # 고블린 녹색 피부
	"C": Color(0.55, 0.40, 0.26), # 동물 갈색 털
	"O": Color(0.95, 0.55, 0.18), # 주황 털(고양이)
}

# 2. 16x16 도트 패턴 데이터 (새 캐릭터/몬스터 추가 시 여기에 패턴만 추가)
#    * 기본은 아래 16x16 도트 패턴을 쓰고, CHARACTER_TEXTURES 에 PNG가 있으면 그 이미지를 우선 사용한다.
const SPRITE_PATTERNS := {
	# 주인공 / 검사 (전신 도트)
	"hero": [
		".....KKKKKK.....",
		"....KHHHHHHK....",
		"...KHHHHHHHHK...",
		"...KHSSSSSSHK...",
		"...KSSKSSKSSK...",
		"...KSSSSSSSSK...",
		"....KKKKKKKK....",
		"...KBBBBBBBBK...",
		"..KSBBBBBBBBSK.W",
		"..KSBBBBBBBBSK.W",
		"..K.BBBBBBBB.K.W",
		"....KBBBBBBK..KW",
		"....KII..IIK..GK",
		"....KII..IIK....",
		"...KKK....KKK...",
		"................",
	],
	# 창병 (붉은 갑옷 + 긴 창)
	"lancer": [
		".....KKKKKK....I",
		"....KGGGGGGK...I",
		"...KRRRRRRRRK..I",
		"...KRSSSSSSRK..I",
		"...KSSKSSKSSK..I",
		"...KSSSSSSSSK..I",
		"....KKKKKKKK...I",
		"...KRRRRRRRRK..I",
		"..KSRRRRRRRRSK.I",
		"..KSRRRRRRRRSK.I",
		"..K.RRRRRRRR.K.I",
		"....KRRRRRRK...I",
		"....KII..IIK...I",
		"....KII..IIK....",
		"...KKK....KKK...",
		"................",
	],
	# 궁수 (초록 의상 + 활)
	"archer": [
		".....KKKKKK.....",
		"....KYYYYYYK....",
		"...KYYYYYYYYK...",
		"...KYSSSSSSYK.K.",
		"...KSSKSSKSSKK.K",
		"...KSSSSSSSSKW.K",
		"....KKKKKKKK.W.K",
		"...KYYYYYYYYKW.K",
		"..KSYYYYYYYYSK.K",
		"..KSYYYYYYYYSKK.",
		"..K.YYYYYYYY.K..",
		"....KCCCCCCK....",
		"....KCC..CCK....",
		"....KCC..CCK....",
		"...KKK....KKK...",
		"................",
	],
	# 마을 NPC (금색 포인트 로브)
	"npc": [
		".....KKKKKK.....",
		"....KWWWWWWK....",
		"...KWWWWWWWWK...",
		"...KWSSSSSSWK...",
		"...KSSKSSKSSK...",
		"...KSSSSSSSSK...",
		"....KKKKKKKK....",
		"...KGGGGGGGGK...",
		"..KSGGGGGGGGSK..",
		"..KSGGGGGGGGSK..",
		"..K.GGGGGGGG.K..",
		"....KGGGGGGK....",
		"....KGGGGGGK....",
		"....KGGGGGGK....",
		"...KKK....KKK...",
		"................",
	],
	# 몬스터 1: 도둑고양이
	"cat": [
		"................",
		"................",
		"...KK......KK...",
		"..KOOK....KOOK..",
		"..KOOOKKKKOOOK..",
		"..KOOOOOOOOOOK..",
		"..KOOKOOOOOKOK..",
		"..KOOOOSSOOOOK..",
		"...KOOOOOOOOK...",
		"...KOOOOOOOOK.KK",
		"..KOOOOOOOOOOKOK",
		"..KOOOOOOOOOOOK.",
		"...KOO....OOK...",
		"..KKK......KKK..",
		"................",
		"................",
	],
	# 몬스터 2: 들개
	"dog": [
		"................",
		"................",
		"..KK........KK..",
		".KCCK......KCCK.",
		".KCCCKKKKKKCCCK.",
		".KCCCCCCCCCCCCK.",
		".KCCKCCCCCCKCCK.",
		".KCCCCRRRRCCCCK.",
		"..KCCCCCCCCCCK..",
		"..KCCCCCCCCCCKKK",
		".KCCCCCCCCCCCCCK",
		".KCCCCCCCCCCCCK.",
		"..KCC......CCK..",
		".KKK........KKK.",
		"................",
		"................",
	],
	# 몬스터 3: 숲 고블린
	"goblin": [
		"................",
		".....KKKKKK.....",
		".KK.KYYYYYYK.KK.",
		"KYYKKYYYYYYKKYYK",
		".KKKYYYYYYYYKKK.",
		"...KYYRYYRYYK...",
		"...KYYYYYYYYK...",
		"....KKKKKKKK....",
		"...KCCCCCCCCK...",
		"..KSCCCCCCCCSK..",
		"..KSCCCCCCCCSK..",
		"....KCCCCCCK....",
		"....KYY..YYK....",
		"...KKK....KKK...",
		"................",
		"................",
	],
}


# --- [메인 호출 함수] 모든 캐릭터·NPC·몬스터 텍스처 일괄 생성 ---
#  쿼터뷰(2D 쿼터뷰) 이미지가 있으면 그것을, 없으면 16x16 도트 패턴을 도트 확대해서 돌려준다.
#  반환 키: hero / lancer / archer / npc / cat / dog / goblin
const CHARACTER_TEXTURES := {
	"hero": "res://assets/characters/hero.png",
	"lancer": "res://assets/characters/lancer.png",
	"archer": "res://assets/characters/archer.png",
	"npc": "res://assets/characters/npc.png",
	"cat": "res://assets/characters/cat.png",
	"dog": "res://assets/characters/dog.png",
	"goblin": "res://assets/characters/goblin.png",
}


static func build_all_textures(pixel_scale: int = 4) -> Dictionary:
	var textures := { }
	for key in SPRITE_PATTERNS.keys():
		var path: String = CHARACTER_TEXTURES.get(key, "")
		if path != "" and ResourceLoader.exists(path):
			textures[key] = load(path)
		else:
			textures[key] = create_texture_from_pattern(SPRITE_PATTERNS[key], pixel_scale)
	return textures


# 캐릭터 한 종류만 필요할 때 (예: 필드 플레이어 1명)
static func get_character_texture(key: String, pixel_scale: int = 4) -> Texture2D:
	var path: String = CHARACTER_TEXTURES.get(key, "")
	if path != "" and ResourceLoader.exists(path):
		return load(path)
	if SPRITE_PATTERNS.has(key):
		return create_texture_from_pattern(SPRITE_PATTERNS[key], pixel_scale)
	return null


# 문자열 패턴 배열을 선명한 도트 ImageTexture로 변환
static func create_texture_from_pattern(rows: Array, pixel_scale: int = 4) -> ImageTexture:
	var height: int = rows.size()
	var width: int = rows[0].length()
	var img := Image.create(width * pixel_scale, height * pixel_scale, false, Image.FORMAT_RGBA8)

	for y in range(height):
		var row_str: String = rows[y]
		for x in range(width):
			var ch: String = row_str[x]
			var col: Color = PALETTE.get(ch, Color(0, 0, 0, 0))
			if col.a > 0.0:
				img.fill_rect(
					Rect2i(x * pixel_scale, y * pixel_scale, pixel_scale, pixel_scale),
					col,
				)

	return ImageTexture.create_from_image(img)

class_name TestNpcList
extends RefCounted

# 시작 구역에서 만날 수 있는 NPC. 시작 지점에는 팀 모집관만 남겨둡니다.
const NPCS: Array[Dictionary] = [{
    "type": "recruit",
    "name": "아린",
    "role": "팀 모집관",
    "cell": Vector2i(15, 40),
}]

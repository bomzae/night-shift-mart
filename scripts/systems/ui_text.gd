class_name UiText
extends RefCounted
## Presentation only. Catalog names remain English on packages and store signs.
const PRODUCTS := {
	"can":"음료 캔", "bread":"빵", "milk":"우유", "glass_drink":"유리병 음료",
	"detergent":"세제", "watermelon":"수박", "frying_pan":"프라이팬",
	"microwave":"전자레인지", "tv":"TV", "chips":"감자칩", "instant_noodles":"즉석 면",
	"cereal":"시리얼", "juice":"주스", "cooking_oil":"식용유", "shampoo":"샴푸",
	"toilet_paper":"화장지", "rice_bag":"쌀", "vacuum_cleaner":"청소기", "appliance":"가전제품"
}
const WEAPONS := {"BASEBALL BAT":"야구 방망이", "SLEDGEHAMMER":"대형 망치", "HEAVY BROOM":"무거운 빗자루"}
const LOSSES := {"unpaid":"미결제 상품", "stolen":"도난 상품", "fire":"화재 피해", "boss":"KING RAT", "broken":"상품 파손", "food":"음식 소비"}
const RAT_STATES := {"SPAWN":"등장", "SEEK_FOOD":"상품 찾는 중", "MOVE_TO_FOOD":"상품에 접근", "EAT":"먹는 중", "TELEGRAPH":"공격 준비", "CHARGE":"돌진", "STAGGER":"비틀거림", "DEFEATED":"처치", "TRAVEL_ZONE":"이동", "PURSUIT":"추격", "CHARGE_RECOVERY":"돌진 후 회복", "REPOSITION":"자리 조정", "RECOIL":"밀려남", "HOLD":"잠시 대기"}

static func product(id: StringName, fallback: String) -> String:
	return PRODUCTS.get(String(id), fallback)

static func weapon(english: String) -> String:
	return WEAPONS.get(english, english)

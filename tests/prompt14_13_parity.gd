extends "res://tests/fixture13_7.gd"
## The same Main fixture runs on the pre-art commit and the animated actor.
func run_checks() -> void:
	for trial in ["floor","dodge","rider","crouched","moving"]:
		await encounter(trial)
	main.queue_free()
	await frames(4)
	quit(1 if failures else 0)

func encounter(trial: String) -> void:
	await starter_main()
	player.health.max_health = 100
	player.health.current_health = 100
	var cart: ShoppingCart = mart.get_node("Cart")
	var rider := trial in ["rider","crouched","moving"]
	await place(cart,Vector3(0,.02,20) if rider else Vector3(5,.02,18))
	player.position = Vector3(0,.5 if rider else .01,20)
	if trial=="crouched": Input.action_press("crouch")
	await frames(20)
	var rat: KingRat = mart.get_node("Bosses").spawn_boss()
	rat.position = Vector3(0,.01,14 if rider else 10)
	rat._charge_wait = 0
	rat.provoke(player)
	check(rat.current_health==300 and player.health.current_health==100,"default HP "+trial)
	var warning := 0
	var charge := 0
	var travel := 0.0
	var speed := 0.0
	var support := false
	var displacement := 0.0
	var first := true
	for tick in 360:
		var old := rat.position
		if trial=="moving" and warning==30: cart.apply_central_impulse(Vector3.RIGHT*cart.mass*1.1)
		if trial=="dodge" and charge==1: Input.action_press("move_right")
		if charge==24: Input.action_release("move_right")
		await frames(1)
		var step := rat.position.slide(Vector3.UP).distance_to(old.slide(Vector3.UP))
		if rat.state==KingRat.State.PURSUIT: speed=maxf(speed,step*60)
		if rat.telegraph_active: warning+=1
		if rat.state==KingRat.State.CHARGE:
			travel+=step
			charge+=1
			if first:
				check(trial!="crouched" or player.crouched,"rider is crouched at launch")
				first=false
		if rider: displacement=maxf(displacement,absf(cart.position.x))
		if player.health.current_health<100 and not support: support=rat.cart_supports(cart,player)
		if rat.state==KingRat.State.CHARGE_RECOVERY: break
	Input.action_release("crouch")
	Input.action_release("move_right")
	print("PARITY ",trial," warning=",warning," charge=",charge," metres=",snappedf(travel,.001)," pursuit=",snappedf(speed,.01)," damage=",100-player.health.current_health," attacks=",rat.charge_count," deck=",support," cart_x=",snappedf(displacement,.001))
	check(warning>=38 and charge>0 and rat.charge_count==1,"real committed attack "+trial)
	if rider: check(support and player.health.current_health<=70,"actual rider damage "+trial)
	if trial=="floor": check(player.health.current_health<=70 and speed>4,"pursuit hits player")
	if trial=="dodge": check(travel>5.7 and player.health.current_health==100,"full charge evaded")
	if trial=="moving": check(displacement>.12,"moving cart during charge")

extends "res://levels/demo2.gd"
## Demo 2b: la promesa de Año Nuevo. El sol no se rompe; los dos se quedan juntos bajo fuegos artificiales.
## Abre escenas/demo2b.tscn y pulsa F6.


func _init() -> void:
	sun_breaks = false
	look_up_page = 16
	final_lines = [["«Quédate un ratito más.»", 24, Color("ffd9a0")], ["¡Feliz Año Nuevo!", 38, Color.WHITE]]
	talk = [
		["Tú", "Hola... Sé que todavía nos falta mucho por conocernos, que hay temas delicados y que a veces las cosas se prestan a malentendidos.", Pose.APART],
		["???", "...Pensé que hoy no ibas a venir.", Pose.APART],
		["", "Te sientas a su lado. Los dos miran el horizonte.", Pose.SIT],
		["Tú", "Pero me gusta mucho estar contigo.", Pose.SIT],
		["Tú", "Aunque hay cosas que aún no termino de entender, siempre quiero que podamos hablarlas con calma.", Pose.SIT],
		["???", "A mí me cuesta hablar. Me da miedo decir algo y que se entienda mal.", Pose.SIT],
		["???", "Pero contigo quiero intentarlo. Aunque sea despacito.", Pose.SIT],
		["Tú", "Hoy, con este año nuevo que empieza, más que nada quiero hacerte una promesa.", Pose.SIT],
		["???", "¿Una promesa?", Pose.SIT],
		["", "Te levantas y tomas sus manos.", Pose.HANDS],
		["Tú", "Quiero verte feliz. Tan feliz como mi alma me lo permita.", Pose.HANDS],
		["Tú", "Déjame regalarte un poco de tranquilidad y de felicidad, aunque sea en ratos pequeños como este.", Pose.HANDS],
		["Tú", "Por favor, no malinterpretes mis intenciones: no busco incomodarte ni pedirte nada a cambio.", Pose.HANDS],
		["???", "No me incomodas. Es solo que no sé qué hacer cuando alguien me trata tan bonito.", Pose.HANDS],
		["Tú", "Es verdad que una gran parte de mi corazón te sigue amando,", Pose.HANDS],
		["Tú", "pero hoy te hablo desde la calma y el cariño puro, solo deseando que estés bien.", Pose.HANDS],
		["", "Sus dedos aprietan los tuyos. Poco a poco, levanta la mirada.", Pose.HANDS],
		["???", "Gracias por decírmelo así, sin apurarme a responder.", Pose.HANDS],
		["Tú", "Sé que no tengo por qué estar donde no se me necesita,", Pose.HANDS],
		["Tú", "pero aprendí que, sin importar qué tan pequeño sea el gesto, siempre vale la pena.", Pose.HANDS],
		["???", "Sí quiero que estés aquí. Solo que no sabía cómo pedírtelo.", Pose.HANDS],
		["Tú", "Así que déjame estar aquí y ayudarte a sonreír un poco.", Pose.HANDS],
		["???", "Ya lo estás logrando. ¿Ves?", Pose.HANDS],
		["Tú", "Feliz Año Nuevo mi amor", Pose.HANDS],
		["???", "Feliz Año Nuevo. Este año quiero empezarlo aquí, contigo.", Pose.HANDS],
	]


func _ready() -> void:
	super()
	_final.position.y = 50.0  # arriba, para no tapar a los dos


## Aquí la protagonista se llama Ari. La caja sigue recibiendo "Tú" (retrato y estilo); solo se cambia el nombre ya escrito.
func interact() -> void:
	super()
	if not GameSession.female:
		return
	for node: Node in _dialog.find_children("*", "", true, false):
		if str(node.get(&"text")).nocasecmp_to("Noa") == 0:
			node.set(&"text", "Ari")


func _sky(sun: Vector2) -> void:
	super(sun)
	if _stage != Stage.ENDING:
		return
	draw_rect(Rect2(-400, -300, 1952, 960), Color(0.08, 0.06, 0.25, 0.6 * smoothstep(0.0, 4.0, _time)))
	for i: int in 5:  # una llamada de dibujo por cohete
		var clock: float = _time - 1.5 - i * 0.55
		if clock < 0.0:
			continue
		var age: float = fposmod(clock, 2.75) / 2.0
		if age > 1.0:
			continue
		var center := Vector2(130.0 + fposmod(i * 263.0 + floorf(clock / 2.75) * 97.0, 900.0), 230.0 + (i * 67) % 130)
		var rays := PackedVector2Array()
		for k: int in 24:
			var dir := Vector2.from_angle(TAU * k / 24.0)
			var reach: float = (90.0 if k % 2 == 0 else 60.0) * (1.0 - pow(1.0 - age, 3.0))
			var fall := Vector2(0, 30.0 * age * age)
			rays.append(center + dir * reach * 0.7 + fall)
			rays.append(center + dir * reach + fall)
		var color: Color = [Color("ffd27a"), Color("ff8fb1"), Color("9fd8ff"), Color("c9a2ff"), Color("b6f0a8")][i]
		color.a = 1.0 - age
		draw_multiline(rays, color, 3.0)


func _ending(sun: Vector2) -> void:
	_crack.alumbrar(sun, 0.3, 620.0)  # el sol sigue entero

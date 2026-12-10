# -*- coding: utf-8 -*-
"""Reescritura de textos (parte B: calle del instituto, instituto, aula, personajes)."""
from rewrite_a import R, LOOP, STAGES, A, L

# ---------------------------------------------------------------- CALLE DEL INSTITUTO
A(91, ["Chris::...y entonces le dije al profe que el perro se había comido el portátil.",
       "Sarah::¿Y se lo creyó?",
       "Chris::Me puso un cero. Y una nota para mis padres.",
       "Evan::(Clásico.)"],
      ["Chris::...and then I told the teacher the dog ate my laptop.",
       "Sarah::And did he believe you?",
       "Chris::He gave me a zero. And a note for my parents.",
       "Evan::(Classic.)"])
A(92, ["Sarah::No le hagas caso, Evan. Siempre se inventa cosas."], ["Sarah::Don't listen to him, Evan. He always makes things up."])
L(91, ["Chris::...y entonces le dije al profe que el perro se había comido el portátil.",
       "Evan::Y te puso un cero y una nota para tus padres.",
       "Chris::...Sarah, ¿se lo has contado tú?",
       "Sarah::¡Yo no he dicho nada!"],
      ["Chris::...and then I told the teacher the dog ate my laptop.",
       "Evan::And he gave you a zero and a note for your parents.",
       "Chris::...Sarah, did you tell him?",
       "Sarah::I didn't say a word!"])
A(93, ["(El coche rojo del profesor Harris. Lo lava cada domingo. Con cariño.)",
       "(Dicen que hasta le ha puesto nombre. No quiero saberlo.)"],
      ["(Mr. Harris's red car. He washes it every Sunday. Lovingly.)",
       "(They say he's even named it. I don't want to know.)"])
A(94, ["(Mejor no apoyarse. Ni respirar cerca.)"], ["(Better not lean on it. Or breathe near it.)"])
A(95, ["(La furgoneta del catering del comedor. Hoy toca puré. Siempre toca puré.)"],
      ["(The canteen's catering van. Today it's mash. It's always mash.)"])
A(96, ["(Huele a croquetas desde aquí. Mentira: huele a puré.)"], ["(Smells like croquettes from here. Lie: it smells like mash.)"])
A(97, ["Chloe::¿Qué miras?",
       "Evan::Nada, nada. Buenos días.",
       "Chloe::Ya. Lo que tú digas."],
      ["Chloe::What are you looking at?",
       "Evan::Nothing, nothing. Morning.",
       "Chloe::Right. Whatever you say."])
A(98, ["Chloe::Si vas a preguntar por el examen, no tengo ni idea. Ni quiero tenerla."],
      ["Chloe::If you're going to ask about the exam, I've no idea. And I don't want one."])
L(97, ["Chloe::¿Qué miras?",
       "Evan::Nada. Es que... hoy te veo igual que ayer.",
       "Chloe::Ya. Y tú pareces cansado. Más de lo normal."],
      ["Chloe::What are you looking at?",
       "Evan::Nothing. It's just... you look the same as yesterday.",
       "Chloe::Right. And you look tired. More than usual."])
A(99, ["(La papelería de enfrente del insti. Bolis, cromos, chuches...)",
       "(Y sobres de cartas de Churrosaur. Peligro para el bolsillo.)"],
      ["(The stationery shop opposite school. Pens, stickers, sweets...)",
       "(And Churrosaur card packs. Danger for the wallet.)"])
A(100, ["(El instituto Harmony. Tres plantas de ladrillo y de armonía, lo justo.)",
        "(Alguien debería decírselo al que le puso el nombre.)"],
       ["(Harmony High School. Three storeys of brick and just about enough harmony.)",
        "(Someone should tell whoever named it.)"])
A(101, ["(Cerrada. La tiene que abrir el conserje... y siempre tarda una eternidad.)"],
       ["(Closed. The caretaker has to open it... and he always takes forever.)"])
A(102, ["(Instituto Harmony. Mi segunda casa. Por desgracia.)",
        "(Examen final de mates en media hora. Lo llevo con muchísima calma. Mentira.)",
        "(La verja sigue cerrada. Me sentaré en el banco a esperar.)"],
       ["(Harmony High. My second home. Unfortunately.)",
        "(Final maths exam in half an hour. I'm taking it very calmly. Lie.)",
        "(The gate's still closed. I'll sit on the bench and wait.)"])
A(103, ["Daniel::¡Por fin! Llevo diez minutos aquí, congelándome.",
        "Daniel::Oye, ¿has estudiado algo o vamos a la fe?",
        "Evan::Voy a la fe.",
        "Daniel::Esa es mi estrategia favorita. Venga, que ya abren."],
       ["Daniel::Finally! I've been freezing here for ten minutes.",
        "Daniel::Hey, did you study anything or are we going on faith?",
        "Evan::Going on faith.",
        "Daniel::My favourite strategy. Come on, they're opening up."])
A(104, ["Daniel::¿Vas a entrar o qué? Que se nos hace tarde."], ["Daniel::Are you coming in or what? We'll be late."])
L(103, ["Daniel::¡Por fin! Llevo diez minutos aquí, congelándome.",
        "Evan::Lo sé. Y vas a preguntarme si he estudiado.",
        "Daniel::...Oye, ¿y si me callo yo y hablas tú, que hoy vienes con guion?"],
       ["Daniel::Finally! I've been freezing here for ten minutes.",
        "Evan::I know. And you're going to ask if I studied.",
        "Daniel::...How about I shut up and you talk, since you came with a script today?"])

# ---------------------------------------------------------------- INSTITUTO
A(105, ["Marcus::Chsss. Espera. Estoy en el jefe final.",
        "Evan::¿En serio? ¿Antes del examen?",
        "Marcus::Hay prioridades, tío. El examen no tiene barra de vida.",
        "Evan::(Pantalla entera. Y la mía hecha una telaraña, escondida en mi taquilla.)",
        "Marcus::...Me han matado. Gracias, ¿eh?"],
       ["Marcus::Shhh. Wait. I'm on the final boss.",
        "Evan::Seriously? Before the exam?",
        "Marcus::Priorities, dude. The exam doesn't have a health bar.",
        "Evan::(A whole screen. Mine's a spiderweb, hidden in my locker.)",
        "Marcus::...I died. Thanks a lot."])
A(106, ["Marcus::Voy por el nivel 47. En mates sigo en el tutorial."], ["Marcus::I'm on level 47. In maths I'm still in the tutorial."])
L(105, ["Marcus::Chsss. Espera. Estoy en el jefe final.",
        "Evan::Pierdes en el segundo ataque. Gira a la izquierda.",
        "Marcus::...¡Eh! ¡No me hagas spoilers de mi propia partida!"],
       ["Marcus::Shhh. Wait. I'm on the final boss.",
        "Evan::You lose on the second attack. Dodge left.",
        "Marcus::...Hey! No spoilers for my own game!"])
A(107, ["Lily::Estirar antes de un examen oxigena el cerebro. Lo he leído.",
        "Evan::¿Dónde?",
        "Lily::En un sitio muy serio. Un vídeo de quince segundos.",
        "Lily::Deberías probarlo. Tienes cara de no haber oxigenado nada en semanas."],
       ["Lily::Stretching before an exam oxygenates the brain. I read it.",
        "Evan::Where?",
        "Lily::Somewhere very serious. A fifteen-second video.",
        "Lily::You should try it. You look like you haven't oxygenated anything in weeks."])
A(108, ["Lily::Uno... dos... Si suspendo, por lo menos estaré flexible."], ["Lily::One... two... If I fail, at least I'll be flexible."])
L(107, ["Lily::Estirar antes de un examen oxigena el cerebro.",
        "Evan::Lo has leído en un vídeo de quince segundos.",
        "Lily::...Eran dieciséis. ¿Cómo lo sabes?"],
       ["Lily::Stretching before an exam oxygenates the brain.",
        "Evan::You read it in a fifteen-second video.",
        "Lily::...It was sixteen. How do you know that?"])
A(109, ["(La fuente. Tiene un chicle pegado en el grifo.)",
        "(Y otro en el botón. Y otro encima del otro. Una obra de arte asquerosa.)",
        "(...Y encima hay un charquito. Genial.)"],
       ["(The water fountain. There's gum stuck to the tap.)",
        "(And more on the button. And one on top of the other. A disgusting work of art.)",
        "(...And there's a puddle too. Great.)"])
A(110, ["(No. Ni loco.)"], ["(No. No way.)"])
A(111, ["(Objetos perdidos. «Para siempre», dice el cartel. Qué optimista.)",
        "(Un bolígrafo, un gorro rosa y... un calcetín tieso.)",
        "(...Me suena. Mejor no pensar de quién era.)"],
       ["(Lost and found. «Forever», says the sign. How optimistic.)",
        "(A pen, a pink hat and... a stiff sock.)",
        "(...It looks familiar. Better not think whose it was.)"])
A(112, ["(El calcetín sigue mirándome.)"], ["(The sock is still looking at me.)"])
A(113, ["(Cartel de «suelo mojado». El suelo está perfectamente seco.)",
        "(Lo pusieron una vez y se olvidaron de que el suelo se seca.)"],
       ["(«Wet floor» sign. The floor is perfectly dry.)",
        "(They put it up once and forgot floors dry.)"])
A(114, ["(Lo he pisado a propósito. Seco. Qué decepción.)"], ["(I stepped on it on purpose. Dry. What a letdown.)"])
A(115, ["(La vitrina de trofeos. Una copa de 1998, un trofeo de ajedrez de cartón...)",
        "(«Mejor asistencia: el conserje». Ni siquiera es una broma. Es un hecho.)"],
       ["(The trophy cabinet. A cup from 1998, a cardboard chess trophy...)",
        "(«Best attendance: the caretaker». It's not even a joke. It's a fact.)"])
A(116, ["(«PROHIBIDO CORRER». Y debajo, a boli: «salvo exámenes».)",
        "(Alguien con sentido común escribió eso.)"],
       ["(«NO RUNNING». And underneath, in pen: «except exams».)",
        "(Someone with common sense wrote that.)"])
A(117, ["(El tablón: «Vendo libro de mates (sin usar)». Mala señal.)",
        "(Otro: «Perdido: mi dignidad, 3ºA». Si la encuentran, que se la queden.)",
        "(Y «El delegado dimite otra vez». Seguimos.)"],
       ["(The notice board: «Selling maths book (unused)». Bad sign.)",
        "(Another: «Lost: my dignity, 3A». If you find it, keep it.)",
        "(And «Class rep resigns again». Business as usual.)"])
A(118, ["(Avisos: «Gato visto en el patio». «Clases particulares de siesta».)",
        "(Y «Taquilla 12 huele RARO». Todos sabemos qué taquilla es.)"],
       ["(Notices: «Cat spotted in the yard». «Private nap lessons».)",
        "(And «Locker 12 smells WEIRD». We all know which locker.)"])
A(119, ["(Cartel de «SE BUSCA»: un bolígrafo azul. Recompensa: 2 € y gratitud eterna.)",
        "(Es el boli que me falta. Tiene que serlo. Siempre es el mío.)"],
       ["(«WANTED» poster: a blue pen. Reward: €2 and eternal gratitude.)",
        "(It's the pen I'm missing. It has to be. It's always mine.)"])
A(120, ["(El reloj del pasillo marca las 8:15. Lleva marcando las 8:15 desde primero.)",
        "(Al menos acierta dos veces al día. Hoy no es una de ellas.)"],
       ["(The hallway clock says 8:15. It's said 8:15 since first year.)",
        "(At least it's right twice a day. Today isn't one of them.)"])
L(120, ["(Las 8:15. Siempre las 8:15.)",
        "(Hoy le tengo envidia: él también está atrapado y no se queja.)"],
       ["(8:15. Always 8:15.)",
        "(Today I envy it: it's stuck too and doesn't complain.)"])
A(121, ["(Un extintor. «En caso de examen: romper el cristal y huir», dicen que dicen.)",
        "(Alguien ha dibujado una flecha hacia la puerta de salida. Muy considerado.)"],
       ["(A fire extinguisher. «In case of exam: break glass and flee», they say.)",
        "(Someone's drawn an arrow towards the exit. Very thoughtful.)"])
A(122, ["(Taquillas. Una tiene pegada una nota: «Quien se haya llevado mi bocadillo, lo sé».)",
        "(Nadie confiesa. Qué tensión para ser solo un bocadillo.)",
        "(...Algo me dice que sé quién ha sido. Y que mide más que yo.)"],
       ["(Lockers. One has a note on it: «Whoever took my sandwich, I know».)",
        "(Nobody confesses. So much tension for just a sandwich.)",
        "(...Something tells me I know who did it. And that he's taller than me.)"])
A(123, ["(Una de las taquillas está entreabierta. Dentro hay... oscuridad.)",
        "(Prefiero no mirar. Hay taquillas que no quieren ser abiertas.)"],
       ["(One locker is ajar. Inside there's... darkness.)",
        "(I'd rather not look. Some lockers don't want to be opened.)"])
A(124, ["(1ºA. Oigo a un profesor decir: «¡Sacad un folio!» y a treinta personas suspirar a la vez.)"],
       ["(1A. I hear a teacher say: «Take out a sheet!» and thirty people sigh at once.)"])
A(125, ["(Mejor no entrar. Es la clase del suspiro.)"], ["(Better not go in. It's the sighing class.)"])
A(126, ["(Sala de profesores. «NO MOLESTAR. Hay café. Y rencor.»)",
        "(Se oye una cafetera y a alguien susurrando «treinta y ocho exámenes... treinta y ocho exámenes...».)"],
       ["(Staff room. «DO NOT DISTURB. There's coffee. And resentment.»)",
        "(I hear a coffee machine and someone whispering «thirty-eight exams... thirty-eight exams...».)"])
A(127, ["(Ni de coña.)"], ["(No way.)"])
A(128, ["(2ºB. «Silencio: aquí se duerme». Se oye un ronquido colectivo.)"],
       ["(2B. «Silence: sleeping in progress». I hear a collective snore.)"])
A(129, ["(Dale cinco minutos y se desmaya hasta el profe.)"], ["(Give it five minutes and even the teacher passes out.)"])
A(130, ["(Biblioteca. «Prohibido respirar fuerte».)",
        "(Contengo la respiración por si acaso. ...Vale, ya no puedo.)"],
       ["(Library. «No heavy breathing».)",
        "(I hold my breath just in case. ...Okay, I can't anymore.)"])
A(131, ["(3ºA. Se oye música de fondo y un profe diciendo «¡apagad eso!». La música sigue.)"],
       ["(3A. Music in the background and a teacher saying «turn that off!». The music keeps playing.)"])
A(132, ["(Por la ventana se ve el patio y un árbol enorme. Amanece.)",
        "(Qué bonito sería estar fuera... durmiendo bajo ese árbol.)"],
       ["(Through the window you can see the yard and a huge tree. Dawn's breaking.)",
        "(How nice it'd be to be out there... sleeping under that tree.)"])
A(133, ["¡Eh, eh, eh! ¿Adónde vas?",
        "Arriba están las clases de los mayores, Evan. No se sube.",
        "Primero el examen de mates. Luego ya veremos lo que se puede.",
        "Evan::...Tenía que intentarlo.",
        "Daniel::Anda, vamos. Que tu examen no se hace solo."],
       ["Hey, hey, hey! Where do you think you're going?",
        "The older kids' classes are upstairs, Evan. You can't go up.",
        "Maths exam first. Then we'll see what's allowed.",
        "Evan::...I had to try.",
        "Daniel::Come on. Your exam won't take itself."])
A(134, ["(Ahora no. Antes el examen. Luego, lo que sea.)"], ["(Not now. Exam first. Then whatever.)"])
A(135, ["(Todavía no. Necesito un minuto más antes de entrar.)"], ["(Not yet. I need one more minute before going in.)"])
A(136, ["(3ºB. Matemáticas. Ahí dentro hay un examen con mi nombre.)",
        "(...Respiro hondo. Vamos allá.)"],
       ["(3B. Maths. There's an exam in there with my name on it.)",
        "(...Deep breath. Here we go.)"])
A(137, ["Daniel::¿Vas a entrar o qué? Que se nos hace tarde.",
        "Evan::...Dame un momento.",
        "Daniel::Oye, tranquilo. Lo peor que puede pasar es que suspendamos.",
        "Evan::Eso no tranquiliza."],
       ["Daniel::Are you going in or what? We'll be late.",
        "Evan::...Give me a moment.",
        "Daniel::Hey, relax. Worst case, we fail.",
        "Evan::That's not relaxing."])
A(138, ["Daniel::Cuando quieras. Yo ya estoy listo... mentira, pero entro contigo."],
       ["Daniel::Whenever you want. I'm ready... lie, but I'll go in with you."])
L(137, ["Daniel::¿Vas a entrar o qué? Que se nos hace tarde.",
        "Evan::Voy a entrar. Sé lo que hay dentro.",
        "Daniel::Oye, hoy estás muy raro. ¿Todo bien?",
        "Evan::...Todo igual. Ese es el problema."],
       ["Daniel::Are you going in or what? We'll be late.",
        "Evan::I'm going in. I know what's inside.",
        "Daniel::Hey, you're being really weird today. You okay?",
        "Evan::...Everything's the same. That's the problem."],
  ["Daniel::Cuando quieras. Pero lo de «ese es el problema» me lo explicas luego, ¿eh?"],
  ["Daniel::Whenever you want. But you'll explain that «that's the problem» thing later, okay?"])
A(139, ["Daniel::¿Vas a entrar o qué? Que se nos hace tarde.",
        "Evan::...Dame un momento.",
        "Daniel::Oye, tranquilo. Lo peor que puede pasar es que suspendamos.",
        "Evan::Eso no tranquiliza."],
       ["Daniel::Are you going in or what? We'll be late.",
        "Evan::...Give me a moment.",
        "Daniel::Hey, relax. Worst case, we fail.",
        "Evan::That's not relaxing."])
A(140, ["Daniel::Cuando quieras. Yo ya estoy listo... mentira, pero entro contigo."],
       ["Daniel::Whenever you want. I'm ready... lie, but I'll go in with you."])
A(141, ["Mr. Harris::Ahora no."], ["Mr. Harris::Not now."])
A(142, ["(La pizarra. «FINAL EXAM». Por si alguien tenía dudas.)",
        "(Abajo, una carita con flecha: «robot». Se le parece bastante.)"],
       ["(The blackboard. «FINAL EXAM». In case anyone had doubts.)",
        "(Underneath, a little face with an arrow: «robot». Looks quite like him.)"])
A(143, ["(Sigo sin saber cuánto vale la x. Y ya no pienso averiguarlo.)"], ["(I still don't know what x is worth. And I'm not planning to find out.)"])
L(142, ["(«FINAL EXAM». Cada vez me suena más a sentencia.)"], ["(«FINAL EXAM». It sounds more like a sentence every time.)"],
  ["(La x vale cinco. Creo. No sé por qué lo creo. Pero lo creo.)"], ["(x is five. I think. I don't know why I think it. But I do.)"])
A(144, ["(Libros de mates de todos los años. El más usado sirve para calzar la puerta.)"],
       ["(Maths books from every year. The most worn one props the door open.)"])
A(145, ["(Fuera hace un día perfecto. Qué falta de respeto, en día de examen.)"],
       ["(It's a perfect day outside. How disrespectful, on exam day.)"])
A(146, ["(No puedo irme en mitad del examen. Por desgracia.)"], ["(I can't leave in the middle of the exam. Sadly.)"])

# Escenas de personaje (valores por defecto): copian las de la escena de nivel
R[147] = R[137]; R[148] = R[138]
LOOP[147] = LOOP[137]
R[149] = R[63]; R[150] = R[64]; R[151] = R[65]
STAGES[152] = STAGES[66]

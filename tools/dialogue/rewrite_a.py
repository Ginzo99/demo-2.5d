# -*- coding: utf-8 -*-
"""Reescritura de textos (parte A: dormitorio, baño, pasillo, salón, calle, bus). ids = #N de texts_view."""
R = {}   # id -> (es, en)
LOOP = {}  # id -> (es, en, rep_es|None, rep_en|None)  (variante a partir de la 2ª vuelta)
STAGES = {}


def A(i, es, en):
    assert len(es) == len(en), i
    R[i] = (es, en)


def L(i, es, en, res=None, ren=None):
    LOOP[i] = (es, en, res, ren)


# ---------------------------------------------------------------- DORMITORIO
A(0, ["(Ni de coña. Si me tumbo otra vez, ya no me levanto hasta mañana.)",
      "(Y lo último que necesito es dormir más. Lo que necesito es que el día deje de escurrirse.)"],
     ["(No way. If I lie down again, I'm not getting up till tomorrow.)",
      "(And the last thing I need is more sleep. What I need is for the day to stop slipping away.)"])
L(0, ["(La cama de siempre. Cada vez que cierro los ojos aquí, los abro aquí.)",
      "(Qué manera más tonta de tenerle miedo a dormir.)"],
     ["(The same old bed. Every time I close my eyes here, I open them here.)",
      "(What a dumb way to be afraid of sleeping.)"],
  ["(Esta cama ya no es un sitio seguro. Es un punto de partida.)"],
  ["(This bed isn't a safe place anymore. It's a starting line.)"])
A(1, ["(No. Si me acuesto ahora, ya no salgo.)"], ["(No. If I lie down now, I won't get out.)"])

A(2, ["(Un azul oscurísimo, sin una nube. Parece pintado.)",
      "(Me eché después de comer, con sol. ¿Cuántas horas me he tragado?)",
      "(Y mañana, examen de mates. Gran planificación, Evan.)"],
     ["(Deep dark blue, not a cloud. Looks painted.)",
      "(I lay down after lunch, in daylight. How many hours did I swallow?)",
      "(And tomorrow, maths exam. Great planning, Evan.)"])
A(3, ["(La calle está muda. Todo el mundo duerme menos yo.)"], ["(The street is silent. Everyone's asleep except me.)"])
L(2, ["(Otra vez esta noche. La misma luna, el mismo silencio, el mismo yo.)",
      "(Si es un sueño, es el más aburrido de la historia.)"],
     ["(This night again. Same moon, same silence, same me.)",
      "(If it's a dream, it's the most boring one ever.)"],
  ["(Cuento las farolas. Siempre sale el mismo número. Qué mierda de consuelo.)"],
  ["(I count the streetlights. Same number every time. What a shitty comfort.)"])

A(4, ["(Cómics, libros de clase y esas novelas que juré que leería.)",
      "(Este tomo no es mío. No sé de quién es ni desde cuándo lo tengo.)"],
     ["(Comics, schoolbooks and those novels I swore I'd read.)",
      "(This one isn't mine. I don't know whose it is or since when I've had it.)"])
A(5, ["(Todo tiene polvo. Menos los cómics.)"], ["(Everything's dusty. Except the comics.)"])
A(6, ["(Ahora no. Primero me aclaro la cabeza.)"], ["(Not now. Let me clear my head first.)"])

A(7, ["(La tele sigue con el menú del juego en bucle. Qué ironía.)",
      "(Tres partidas a medias y una sin empezar. Yo, terminando cosas, ya me conoces.)"],
     ["(The TV is still looping the game menu. Ironic.)",
      "(Three half-finished saves and one I never started. Me, finishing things, you know me.)"])
A(8, ["(Luego. Seguro que luego.)"], ["(Later. Surely later.)"])

A(9, ["(Mi balón, un poco desinflado.)",
      "(Papá me enseñó a darle con la izquierda. Ya ni me acuerdo de cómo se hacía.)"],
     ["(My football, a bit flat.)",
      "(Dad taught me to kick with my left foot. I don't even remember how anymore.)"])
A(10, ["(Puedo darle unos toques si camino hacia él... sin romper nada, a ser posible.)"],
      ["(I could juggle it if I walk into it... without breaking anything, ideally.)"])

A(11, ["(La mochila sigue colgada de la silla, como la dejé.)",
       "(Dentro están los apuntes del examen. Mejor no abrirla: igual se me van las ganas de todo.)"],
      ["(My backpack is still hanging on the chair, just as I left it.)",
       "(My exam notes are inside. Better not open it: I might lose the will to do anything.)"])
A(12, ["(Luego la ordeno. Seguro que luego.)"], ["(I'll sort it later. Surely later.)"])

A(13, ["(Hojas por el suelo... mis deberes de mates.)",
       "(«Mates, tema 5». Y en rojo, subrayado dos veces: ¡EXAMEN VIERNES!)",
       "(Los tres primeros, hechos y hasta bien. El 15 entre 3 y el 7 por 3, en blanco.)",
       "(Y el de «4 más algo son 9» me mira fijamente. Como si yo supiera.)"],
      ["(Sheets all over the floor... my maths homework.)",
       "(«Maths, unit 5». And in red, underlined twice: EXAM FRIDAY!)",
       "(The first three are done, even right. The 15 divided by 3 and the 7 times 3 are blank.)",
       "(And «4 plus something is 9» is staring at me. As if I knew.)"])
A(14, ["(Ya lo sé. El examen. No hace falta que me lo recordéis.)"], ["(I know. The exam. You don't have to remind me.)"])
L(13, ["(Los mismos deberes, con los mismos huecos en blanco.)",
       "(Juraría que ya los he rellenado. Pero el papel dice que no.)"],
      ["(The same homework, with the same blanks.)",
       "(I could swear I've filled them in already. But the paper says no.)"],
  ["(El «algo» era 5. Lo sé. No sé cómo lo sé.)"],
  ["(The «something» was 5. I know it. I don't know how I know.)"])

A(15, ["(Los deberes siguen tirados por el suelo.)",
       "(Los recojo y los meto en la carpeta. Están a medias, pero a medias es más que nada.)"],
      ["(The homework is still on the floor.)",
       "(I pick it up and put it in the folder. It's half done, but half is better than nothing.)"])
A(16, ["(La mochila. La carpeta con los deberes, el estuche, el libro de mates...)",
       "(Al hombro. Ahora, a desayunar algo antes de irme.)"],
      ["(The backpack. The folder with my homework, the pencil case, the maths book...)",
       "(On my shoulder. Now, a bite to eat before I go.)"])
A(17, ["Mamá::¡EVAN! ¡Que son las siete y media!",
       "Mamá::¡Como pierdas el autobús te vas andando, eh!",
       "Evan::¡Que ya voy, ya voy...!"],
      ["Mum::EVAN! It's half past seven!",
       "Mum::If you miss the bus you're walking, you hear me!",
       "Evan::I'm coming, I'm coming...!"])
A(18, ["Mamá::¡Evan! ¿¡No te habrás vuelto a dormir!?",
       "Mamá::¡Los deberes y la mochila, que no llegas!"],
      ["Mum::Evan! Don't tell me you've gone back to sleep!?",
       "Mum::Homework and backpack, you'll be late!"])
A(19, ["Mamá::¡Y no te dejes la mochila, que te conozco!"], ["Mum::And don't forget your backpack, I know you!"])
A(20, ["Mamá::¡Evan! ¡Baja ya, que se te enfría el desayuno!"], ["Mum::Evan! Come down, your breakfast's getting cold!"])
A(21, ["Mamá::¡EVAN! ¿¡Bajas o qué!?",
       "Mamá::¡Que subo yo, eh! ¡Y no te va a gustar!"],
      ["Mum::EVAN! Are you coming down or what!?",
       "Mum::I'm coming up, you know! And you won't like it!"])

# ---------------------------------------------------------------- BAÑO
A(22, ["(Cara de almohada y pelo de erizo enchufado. Un clásico.)",
       "(Pero hoy los ojos pesan más que la cara entera. Como si llevara semanas sin dormir bien.)"],
      ["(Pillow face and hair like a plugged-in hedgehog. A classic.)",
       "(But today my eyes weigh more than my whole face. Like I haven't slept properly in weeks.)"])
A(23, ["(Un poco de agua en la cara. Algo mejor.)"], ["(A splash of water on my face. A bit better.)"])
L(22, ["(Mismo reflejo, misma cara. Solo que ahora sé que me estoy mirando.)"],
      ["(Same reflection, same face. Only now I know I'm looking at myself.)"])
A(24, ["(La bañera. El patito de goma lleva aquí desde que tengo memoria.)",
       "(Se llama Capitán. No hagas preguntas.)"],
      ["(The bathtub. The rubber duck has been here as long as I can remember.)",
       "(His name is Captain. Don't ask.)"])
A(25, ["(Capitán vigila la bañera. Siempre alerta.)"], ["(Captain watches over the tub. Always alert.)"])
L(24, ["(Capitán sigue en su puesto, tan sereno. Lo envidio.)"], ["(Captain's still at his post, so calm. I envy him.)"])
A(26, ["(La toalla azul es la mía. La rosa también, cuando la azul está mojada.)",
       "(La grande, la de rayas, era de papá. Nadie la usa. Nadie la quita.)"],
      ["(The blue towel is mine. The pink one too, when the blue one's wet.)",
       "(The big striped one is Dad's. Nobody uses it. Nobody moves it.)"])
A(27, ["(Champú, cremas, papel de reserva y una vela que huele a «brisa marina».)",
       "(El mar no huele así. Lo sé porque fui con papá.)"],
      ["(Shampoo, creams, spare toilet paper and a candle that smells of «sea breeze».)",
       "(The sea doesn't smell like that. I know because I went with Dad.)"])
A(28, ["(La báscula. Hoy no, gracias.)"], ["(The scale. Not today, thanks.)"])
A(29, ["(He dicho que hoy no.)"], ["(I said not today.)"])
A(30, ["(Todavía no. Aún me queda algo por hacer aquí dentro.)"], ["(Not yet. I've still got something to do in here.)"])

# ---------------------------------------------------------------- PASILLO
A(31, ["(Una foto de la playa. Salgo con los ojos cerrados, como en todas.)",
       "(En el cuenco, las llaves de mamá y las mías. Las de papá no. Se las lleva siempre.)"],
      ["(A photo from the beach. I've got my eyes shut, like in all of them.)",
       "(In the bowl, Mum's keys and mine. Not Dad's. He always takes them.)"])
A(32, ["(La lámpara de la abuela. Da más ambiente que luz.)"], ["(Grandma's lamp. More atmosphere than light.)"])
L(31, ["(Las llaves de casa. Las de papá siguen sin estar. Lo comprobé ayer. Y hoy lo vuelvo a comprobar.)"],
      ["(The house keys. Dad's still aren't here. I checked yesterday. And I check again today.)"],
  ["(La lámpara de la abuela. Lo único de esta casa que hoy no me da mala espina.)"],
  ["(Grandma's lamp. The only thing in this house that doesn't give me the creeps today.)"])
A(33, ["(La ropa sucia desborda. Y ese calcetín lleva colgando desde el lunes.)",
       "(Me toca poner la lavadora. Siempre me toca cuando ya no queda ropa.)"],
      ["(The laundry's overflowing. And that sock's been hanging there since Monday.)",
       "(It's my turn to do the washing. It's always my turn when there's nothing left to wear.)"])
A(34, ["(Mis zapatillas rojas, con barro del partido del martes.)",
       "(Si mamá las ve así, me mata. Con cariño, pero me mata.)"],
      ["(My red trainers, muddy from Tuesday's match.)",
       "(If Mum sees them like this, she'll kill me. Lovingly, but she'll kill me.)"])
A(35, ["(Michi nos mira desde el cuadro. Juzgando, como siempre.)"], ["(Michi watches us from the painting. Judging, as always.)"])
A(36, ["(El chubasquero amarillo de papá. Lo reconocerían desde un avión.)",
       "(Lleva ahí colgado más tiempo del que me gusta contar. Seco, como si nunca hubiera llovido.)"],
      ["(Dad's yellow raincoat. You could spot it from a plane.)",
       "(It's been hanging there longer than I like to count. Dry, as if it had never rained.)"])
L(36, ["(El chubasquero sigue ahí. Todo sigue ahí. Lo que no sé es qué falta.)"],
      ["(The raincoat's still there. Everything's still there. What I don't know is what's missing.)"])
A(37, ["(Un dibujo mío de cuando era pequeño: la casa, papá, mamá, yo... y Michi.)",
       "(Le pinté chimenea echando humo. Nuestra casa no tiene chimenea.)",
       "(Los tres de la mano. Eso sí que hace años que no lo veo.)"],
      ["(A drawing I did as a kid: the house, Dad, Mum, me... and Michi.)",
       "(I drew a chimney with smoke. Our house has no chimney.)",
       "(The three of us holding hands. That I haven't seen in years.)"])
A(38, ["(Mi cuarto. Ya he estado ahí todo el día. Demasiado.)"], ["(My room. I've been in there all day. Too much.)"])
A(39, ["(El baño tendrá que esperar un momento.)"], ["(The bathroom will have to wait a moment.)"])
A(40, ["(El baño. Ese cartel lo dibujé yo con siete años.)",
       "(Mamá dice que es «arte contemporáneo». Nadie se atreve a quitarlo.)",
       "(...Y, ahora que lo pienso, llevo todo el día sin ir.)"],
      ["(The bathroom. I drew that sign when I was seven.)",
       "(Mum says it's «contemporary art». Nobody dares take it down.)",
       "(...And, now that I think about it, I haven't been all day.)"])
A(41, ["(La habitación de mamá.)",
       "(Nunca me han dejado entrar. Y nunca he preguntado por qué. Igual ya va siendo hora.)"],
      ["(Mum's room.)",
       "(They've never let me in. And I've never asked why. Maybe it's about time.)"])
A(42, ["(Todavía no. Aún tengo cosas que hacer aquí arriba.)"], ["(Not yet. I've still got things to do up here.)"])
A(43, ["(Se oye la tele del salón. Papá se habrá quedado frito con las noticias.)",
       "(...Eso, o no me acuerdo de la última vez que lo oí roncar.)"],
      ["(I can hear the TV downstairs. Dad must have fallen asleep to the news.)",
       "(...That, or I can't remember the last time I heard him snore.)"])
A(44, ["Mamá::¡Te oigo arrastrar los pies! ¡Más rápido, que no llegas!"], ["Mum::I can hear you dragging your feet! Hurry up, you'll be late!"])

# ---------------------------------------------------------------- SALÓN / COCINA
A(45, ["(Mi dibujo de cuando tenía seis años: una casa, un sol y un señor que podría ser papá... o un árbol.)",
       "(Papá dice que es su obra favorita. No lo ha quitado en diez años.)"],
      ["(My drawing from when I was six: a house, a sun and a man who could be Dad... or a tree.)",
       "(Dad says it's his favourite piece. He hasn't taken it down in ten years.)"])
A(46, ["(La lista de la compra: «leche», «pan» y «¿?». Me da miedo preguntar qué es el «¿?».)"],
      ["(The shopping list: «milk», «bread» and «?». I'm scared to ask what the «?» is.)"])
L(45, ["(El dibujo, la lista, los imanes. Todo exactamente donde lo dejé... ayer.)"],
      ["(The drawing, the list, the magnets. Everything exactly where I left it... yesterday.)"],
  ["(La lista sigue pidiendo «¿?». Me sé el día entero y aún no sé qué es el «¿?».)"],
  ["(The list still asks for «?». I know the whole day by heart and I still don't know what the «?» is.)"])
A(47, ["(Los platos de la cena. Hoy me toca fregar a mí.)",
       "(...Mañana. Hoy me toca mañana. Fregar de noche es de gente con otra vida.)"],
      ["(Dinner plates. It's my turn to wash up.)",
       "(...Tomorrow. Today it's my turn tomorrow. Washing up at night is for people with another life.)"])
A(48, ["(Lentejas de ayer. Y de anteayer.)",
       "(Papá cocinaba como si fuera a cenar un regimiento. Mamá cocina para dos y le sobra la mitad.)"],
      ["(Yesterday's lentils. And the day before's.)",
       "(Dad used to cook as if a regiment was coming for dinner. Mum cooks for two and half is left over.)"])
A(49, ["(Tres sillas. La de la cabecera es la de papá.)",
       "(Siempre está impecable, como si nadie se sentara nunca en ella. Mamá la limpia más que las otras.)"],
      ["(Three chairs. The one at the head is Dad's.)",
       "(It's always spotless, as if nobody ever sat in it. Mum cleans it more than the others.)"])
A(50, ["(Hay un día marcado en rojo: el viernes. Sin nota, solo el círculo.)",
       "(No recuerdo quién lo marcó. Ni por qué. Y me da mala espina.)"],
      ["(One day is circled in red: Friday. No note, just the circle.)",
       "(I don't remember who circled it. Or why. And it gives me a bad feeling.)"])
L(50, ["(El círculo rojo. Viernes. Hoy. Otra vez hoy.)",
       "(Esto no es casualidad. Lo que no sé es qué se supone que tengo que hacer.)"],
      ["(The red circle. Friday. Today. Today again.)",
       "(This is no coincidence. What I don't know is what I'm supposed to do.)"],
  ["(Viernes. En rojo. Como una alarma que nadie apaga.)"],
  ["(Friday. In red. Like an alarm nobody turns off.)"])
A(51, ["(Papá y yo en la playa. Yo era tan canijo que tenía que estirar el brazo para cogerle la mano.)",
       "(Él iba descalzo, con los vaqueros remangados. Yo no quise quitarme las zapatillas rojas.)",
       "(La hizo mamá, supongo. Ella no sale en ninguna foto de esta casa.)",
       "(...Nunca me había parado a pensarlo.)"],
      ["(Dad and me at the beach. I was so tiny I had to stretch my arm up to hold his hand.)",
       "(He was barefoot, jeans rolled up. I refused to take off my red trainers.)",
       "(Mum took it, I guess. She's not in any photo in this house.)",
       "(...I'd never stopped to think about it.)"])
L(51, ["(Papá sonríe. Yo no me acuerdo de cómo era su voz.)",
       "(Eso es lo que más me asusta de hoy: que se me esté olvidando.)"],
      ["(Dad's smiling. I can't remember what his voice sounded like.)",
       "(That's what scares me most about today: that I'm forgetting.)"])
A(52, ["(La tele sigue encendida y el salón, vacío. Nadie la ha apagado.)",
       "(«Última hora: no está pasando nada. Una paloma local se niega a moverse».)",
       "(El presentador lo cuenta con la cara más seria del mundo. Y la paloma sale con corona.)"],
      ["(The TV is still on and the living room's empty. Nobody turned it off.)",
       "(«Breaking news: nothing is happening. A local pigeon refuses to move».)",
       "(The anchor says it with the straightest face in the world. And the pigeon wears a crown.)"])
A(53, ["(«Nuevo rey», pone. Yo a esa paloma la respeto.)"], ["(«New king», it says. I respect that pigeon.)"])
L(52, ["(La paloma, la corona, el presentador. Todo igual, palabra por palabra.)",
       "(Hasta el parpadeo del presentador. Joder.)"],
      ["(The pigeon, the crown, the anchor. All identical, word for word.)",
       "(Even the anchor's blink. Fuck.)"],
  ["(«Nuevo rey», pone. Lo sé. Ya lo he leído. Y aun así me hace gracia.)"],
  ["(«New king», it says. I know. I've read it already. And it still makes me laugh.)"])
A(54, ["(Palomitas a medio comer y una taza de café frío.)",
       "(El mando está aquí. Podría apagar la tele, pero entonces la casa se queda demasiado callada.)"],
      ["(Half-eaten popcorn and a cold cup of coffee.)",
       "(The remote's here. I could turn the TV off, but then the house gets too quiet.)"])
A(55, ["(El sofá aún está calentito. La manta, hecha un nudo, como siempre.)",
       "(Aquí es donde papá «solo descansaba los ojos un momento».)"],
      ["(The sofa's still warm. The blanket, in a knot, as always.)",
       "(This is where Dad would «just rest his eyes for a moment».)"])
A(56, ["(La butaca del abuelo. Desde que no está, nadie se sienta en ella.)",
       "(El tapete lo hizo la abuela. Pica muchísimo y nadie se atreve a quitarlo.)"],
      ["(Grandad's armchair. Since he's gone, nobody sits in it.)",
       "(Grandma made the doily. It itches like hell and nobody dares remove it.)"])
A(57, ["(Libros de cocina y guías de viaje de sitios a los que nunca fuimos.)",
       "(Y un álbum de fotos cerrado con celo. Siempre ha estado así. Nunca he preguntado.)"],
      ["(Cookbooks and travel guides to places we never went.)",
       "(And a photo album sealed with tape. It's always been like that. I've never asked.)"])
A(58, ["(Luna llena. En la casa de enfrente también hay luz.)",
       "(Me pregunto si alguien estará mirando mi ventana igual que yo la suya.)"],
      ["(Full moon. The house across the street has its lights on too.)",
       "(I wonder if someone's looking at my window the way I'm looking at theirs.)"])
A(59, ["(La puerta de la calle.)",
       "(Fuera es de noche. Y yo tengo la cabeza en otro sitio.)"],
      ["(The front door.)",
       "(It's night out there. And my head is somewhere else.)"])
A(60, ["(Todavía no puedo irme.)",
       "(Antes tengo que prepararme: la mochila, los deberes y algo en el estómago.)"],
      ["(I can't leave yet.)",
       "(First I need to get ready: backpack, homework and something in my stomach.)"])
A(61, ["(Respira, Evan. Es solo un viernes.)"], ["(Breathe, Evan. It's just a Friday.)"])
A(62, ["(Arriba no hay nada que me interese ahora.)"], ["(There's nothing upstairs I want right now.)"])
A(63, ["Mamá::¡Mira quién se ha levantado! Pensaba que habías echado raíces.",
       "Mamá::Había hecho cena, ¿eh? Pero como no dabas señales de vida...",
       "Mamá::...pensé que ya no cenabas. Así que me la he comido yo.",
       "Evan::¿Toda?",
       "Mamá::Toda. Estaba buenísima.",
       "Evan::Qué generosidad.",
       "Evan::¿Y papá? ¿Ha llamado?",
       "Mamá::Papá no viene esta semana. Le han vuelto a mandar fuera del país.",
       "Evan::...Otra vez.",
       "Mamá::Ya lo sé, cariño. Se pasa el día trabajando para que no nos falte de nada.",
       "Evan::Ya. Pero a mí me falta él.",
       "Mamá::...",
       "Mamá::Anda. Coge una pizza de la nevera y te la haces."],
      ["Mum::Look who's up! I thought you'd taken root.",
       "Mum::I did make dinner, you know? But you showed no signs of life...",
       "Mum::...so I figured you weren't eating. So I ate it myself.",
       "Evan::All of it?",
       "Mum::All of it. It was delicious.",
       "Evan::How generous.",
       "Evan::And Dad? Has he called?",
       "Mum::Dad's not coming home this week. They've sent him abroad again.",
       "Evan::...Again.",
       "Mum::I know, sweetheart. He works all day so we want for nothing.",
       "Evan::Yeah. But I miss him.",
       "Mum::...",
       "Mum::Come on. Grab a pizza from the freezer and heat it up."])
A(64, ["Mamá::La pizza está en la nevera, Evan. No tiene pérdida.",
       "Mamá::Y no me mires así. Yo también le echo de menos."],
      ["Mum::The pizza's in the freezer, Evan. You can't miss it.",
       "Mum::And don't look at me like that. I miss him too."])
A(65, ["Mamá::¿Qué haces aún por aquí? Dientes y a la cama, que mañana hay clase.",
       "Mamá::Y nada de consola, ¿eh? Que te conozco."],
      ["Mum::What are you still doing here? Teeth and bed, you've got school tomorrow.",
       "Mum::And no console, okay? I know you."])
# #66 (stage_lines) se trata aparte en STAGES
A(67, ["Mamá::¡Buenos días, dormilón! Te he dejado el desayuno en la mesa.",
       "(Zumo, cereales y tostadas. Mamá no falla nunca en esto. Eso no cambia.)",
       "Mamá::Come rápido, que como pierdas el autobús no te llevo, ¿eh?",
       "Evan::Que sí, que sí...",
       "(...)",
       "(Listo. Mochila a la espalda y a la calle.)"],
      ["Mum::Good morning, sleepyhead! I left your breakfast on the table.",
       "(Juice, cereal and toast. Mum never fails at this. That doesn't change.)",
       "Mum::Eat quickly, if you miss the bus I'm not driving you, okay?",
       "Evan::Yes, yes...",
       "(...)",
       "(Done. Backpack on and out the door.)"])
A(68, ["Mamá::¡Evan! ¿Qué haces todavía aquí? ¡El autobús no espera!"], ["Mum::Evan! What are you still doing here? The bus won't wait!"])
A(69, ["Mamá::¿¡Sigues ahí!? ¡A la calle!", "Mamá::¡Que me voy a enfadar, Evan! ¡Fuera!"],
      ["Mum::You're still here!? Out you go!", "Mum::I'm going to get angry, Evan! Out!"])
STAGES[66] = ([["Mamá::¡¿Todavía así?! ¡Que son las siete y media, Evan!", "Mamá::Los deberes y la mochila. ¡Corre!", "Evan::Que síii..."],
               ["Mamá::El desayuno está en la mesa. Siéntate y come, que se enfría."],
               ["Mamá::¿Qué haces aquí plantado? ¡El autobús, Evan! ¡Fuera!"],
               ["Mamá::¿Otra vez por aquí? ¡Que llegas tarde! Vamos, vamos."]],
              [["Mum::You're still like that?! It's half past seven, Evan!", "Mum::Homework and backpack. Hurry!", "Evan::Yeees..."],
               ["Mum::Breakfast's on the table. Sit down and eat, it's getting cold."],
               ["Mum::What are you doing standing there? The bus, Evan! Out!"],
               ["Mum::Here again? You'll be late! Go, go."]])

# ---------------------------------------------------------------- CALLE
A(70, ["(La panadería de la esquina. Huele a pan recién hecho desde aquí.)",
       "(No hay tiempo... aunque una napolitana de chocolate...)",
       "(No. Concéntrate, Evan.)"],
      ["(The corner bakery. You can smell fresh bread from here.)",
       "(No time... although a chocolate pastry...)",
       "(No. Focus, Evan.)"])
A(71, ["(Sigue oliendo de maravilla. Esto es una tortura.)"], ["(It still smells amazing. This is torture.)"])
L(70, ["(El mismo olor a pan. Hoy sí me la compro... no. Hoy tampoco.)"],
      ["(The same bread smell. Today I'm buying one... no. Not today either.)"])
A(72, ["(Un banco. Por las tardes siempre hay alguien dando de comer a las palomas.)",
       "(Ahora no hay nadie. Hasta las palomas parecen tener prisa.)"],
      ["(A bench. In the afternoons there's always someone feeding the pigeons.)",
       "(Now there's nobody. Even the pigeons seem to be in a hurry.)"])
A(73, ["(Un gato naranja me mira fijamente desde el portal de al lado.)",
       "(Se parece a Michi, el del cuadro del pasillo.)"],
      ["(An orange cat stares at me from the next doorway.)",
       "(He looks like Michi, the one in the hallway painting.)"])
A(74, ["(Sigue mirándome. Juzgando, como Michi.)"], ["(He's still staring. Judging, like Michi.)"])
L(73, ["(El gato me mira igual que ayer. Y que antes de ayer. Este sabe algo.)"],
      ["(The cat stares at me just like yesterday. And the day before. This one knows something.)"],
  ["(No parpadea. Ni una sola vez.)"], ["(He doesn't blink. Not once.)"])
A(75, ["(Mi casa. Desde fuera parece más pequeña.)",
       "(En la ventana hay una camiseta de papá tendida. Hace días que debería estar seca.)"],
      ["(My house. It looks smaller from outside.)",
       "(There's one of Dad's T-shirts hanging at the window. It should have dried days ago.)"])
A(76, ["(Un utilitario verde de los de toda la vida. No sé cómo arranca.)",
       "(Lleva ahí aparcado desde que tengo memoria. Casi es de la familia.)"],
      ["(A green runabout of the classic kind. I don't know how it starts.)",
       "(It's been parked there as long as I can remember. Almost part of the family.)"])
A(77, ["(Tiene más años que yo. Y más kilómetros que mi bici.)"], ["(It's older than me. And has more mileage than my bike.)"])
A(78, ["(Ya he salido. No voy a volver ahora, salvo que me haya dejado algo.)"], ["(I'm already out. I'm not going back now, unless I forgot something.)"])
A(79, ["(Uf... qué frío. Si ni siquiera ha amanecido del todo.)",
       "(El autobús para en la esquina de la derecha. Como lo pierda, mamá me mata.)"],
      ["(Ugh... freezing. It's not even properly light yet.)",
       "(The bus stops at the corner on the right. If I miss it, Mum will kill me.)"])
A(80, ["(La parada. Según el cartel, el autobús pasa a las ocho menos diez.)",
       "(Llego justo. Por una vez en la vida.)"],
      ["(The stop. According to the sign, the bus comes at ten to eight.)",
       "(I'm right on time. For once in my life.)"])

# ---------------------------------------------------------------- BUS
A(81, ["Jade::Zzz...",
       "(Jade duerme con la boca abierta y la cabeza pegada al cristal.)",
       "(Cada mañana igual. Respeto absoluto.)"],
      ["Jade::Zzz...",
       "(Jade sleeps with her mouth open and her head against the glass.)",
       "(Every morning the same. Absolute respect.)"])
A(82, ["Jade::Zzz... cinco minutitos más, mamá..."], ["Jade::Zzz... five more minutes, mum..."])
L(81, ["Jade::Zzz...",
       "(Duerme igual que ayer. La misma postura. El mismo hilillo.)",
       "(Ni un centímetro de diferencia. Me estoy asustando.)"],
      ["Jade::Zzz...",
       "(She sleeps just like yesterday. Same posture. Same drool.)",
       "(Not an inch of difference. I'm getting scared.)"])
A(83, ["Mike::Tío, ¿has visto el vídeo que subí ayer? ¡Ya tiene doce visitas!",
       "Evan::Doce... Enhorabuena.",
       "Mike::Seis son mías, pero cuentan igual."],
      ["Mike::Dude, did you see the video I posted yesterday? It's got twelve views already!",
       "Evan::Twelve... Congratulations.",
       "Mike::Six are mine, but they still count."])
A(84, ["Mike::Dale like, ¿eh? Que te veo."], ["Mike::Hit like, yeah? I'm watching you."])
L(83, ["Mike::Tío, ¿has visto el vídeo que subí ayer? ¡Ya tiene doce visitas!",
       "Evan::Seis son tuyas. Lo sé.",
       "Mike::...Oye, ¿cómo lo sabes?"],
      ["Mike::Dude, did you see the video I posted yesterday? It's got twelve views already!",
       "Evan::Six are yours. I know.",
       "Mike::...Wait, how do you know that?"])
A(85, ["Tommy::Oye, Evan... ¿no te parece que en este bus somos todos como muy... los mismos?",
       "Evan::...",
       "Evan::(Mejor no pensarlo mucho.)"],
      ["Tommy::Hey, Evan... don't you feel like everyone on this bus is kind of... the same?",
       "Evan::...",
       "Evan::(Better not think about it too much.)"])
A(86, ["Tommy::Es que es muy raro, tío."], ["Tommy::It's just really weird, man."])
L(85, ["Tommy::Evan. ¿Tú también lo notas?",
       "Evan::¿El qué?",
       "Tommy::...No sé. Se me ha olvidado. Pero era importante."],
      ["Tommy::Evan. Do you feel it too?",
       "Evan::Feel what?",
       "Tommy::...I don't know. I forgot. But it was important."])
A(87, ["John::Shhh. Tengo los cascos puestos.",
       "Evan::Pero si no te he dicho nada.",
       "John::Ya. Pero ibas a decirlo."],
      ["John::Shhh. I've got my headphones on.",
       "Evan::But I haven't said anything.",
       "John::Yeah. But you were going to."])
L(87, ["John::Shhh.",
       "Evan::...Ni te he saludado.",
       "John::No hace falta. Ya sé lo que ibas a decir."],
      ["John::Shhh.",
       "Evan::...I haven't even said hi.",
       "John::Don't need to. I already know what you were going to say."])
A(88, ["Brandon::Hoy toca educación física. Llevo el chándal debajo, por si acaso.",
       "Evan::¿Por si acaso qué?",
       "Brandon::Por si acaso, Evan. Por si acaso."],
      ["Brandon::We've got PE today. I'm wearing my tracksuit underneath, just in case.",
       "Evan::Just in case what?",
       "Brandon::Just in case, Evan. Just in case."])
L(88, ["Brandon::Hoy toca educación física. Llevo el chándal debajo.",
       "Evan::Ya lo sé. Por si acaso.",
       "Brandon::...Tío, qué mal rollo das."],
      ["Brandon::We've got PE today. I'm wearing my tracksuit underneath.",
       "Evan::I know. Just in case.",
       "Brandon::...Dude, you're creeping me out."])
A(89, ["Conductor::Siéntate, chaval, que como frene te comes la barra.",
       "Evan::Vale, vale..."],
      ["Driver::Sit down, kid, if I brake you'll eat that pole.",
       "Evan::Okay, okay..."])
A(90, ["Conductor::Que te sientes, hombre."], ["Driver::Sit down, man."])
L(89, ["Conductor::Siéntate, chaval, que como frene...",
       "Evan::...te como la barra. Ya.",
       "Conductor::Qué rápido aprendéis hoy."],
      ["Driver::Sit down, kid, if I brake...",
       "Evan::...I'll eat the pole. Yeah.",
       "Driver::You kids learn fast today."])

# -*- coding: utf-8 -*-
"""Reescritura de textos de secuencias (propiedades exportadas con valores en escena). ids = orden de texts_original_b.json."""
RC = {}


def C(i, es, en):
    assert len(es) == len(en), i
    RC[i] = (es, en)


C(0, ["(Mamá preocupada, Daniel con el examen, papá escribiendo desde el trabajo...)",
      "(Todos para decirme que mañana es viernes. Gracias, ya lo sé.)"],
     ["(Mum worried, Daniel on about the exam, Dad writing from work...)",
      "(All of them to tell me tomorrow is Friday. Thanks, I know.)"])
C(1, ["...", "Mmm... ¿Qué hora es?", "Todo está en silencio.", "¿Cuánto tiempo llevo durmiendo?"],
     ["...", "Mmm... What time is it?", "Everything is silent.", "How long have I been asleep?"])
C(2, ["(Por la rendija de las cortinas no entra nada de luz.)",
      "(Un momento... ¿ya es de noche?)",
      "(Me eché un rato después de comer y he dormido todo el día. Genial.)",
      "(Y mañana, examen final de mates. Fantástico.)",
      "(Bueno. Primero, a ver qué me he perdido.)"],
     ["(No light comes through the gap in the curtains.)",
      "(Wait... is it night already?)",
      "(I lay down after lunch and slept all day. Great.)",
      "(And tomorrow, final maths exam. Fantastic.)",
      "(Well. First, let's see what I've missed.)"])
C(3, ["(A la cama. Aunque después de dormir todo el día no tengo ni pizca de sueño.)",
      "(Cierro los ojos y ya está. Mañana será otro día.)",
      "(...Eso espero.)"],
     ["(To bed. Even though after sleeping all day I'm not sleepy at all.)",
      "(I close my eyes and that's it. Tomorrow will be another day.)",
      "(...I hope.)"])
C(4, ["(Mmm... ¿ya es de día?)",
      "(Las siete y media. Me he dormido, claro.)",
      "(Viernes. Examen. Venga, Evan... arriba.)"],
     ["(Mmm... is it morning already?)",
      "(Half past seven. I overslept, of course.)",
      "(Friday. Exam. Come on, Evan... up.)"])
C(5, ["(Bueno... ya que estoy aquí.)"], ["(Well... since I'm here.)"])
C(6, ["(Me siento diez kilos más ligero.)"], ["(I feel ten kilos lighter.)"])
C(7, ["(Bueno... ya lo intentaré luego.)"], ["(Well... I'll try again later.)"])
C(8, ["(Cepillo, pasta... allá vamos.)"], ["(Brush, paste... here we go.)"])
C(9, ["(Arriba, abajo, las muelas de atrás... y la lengua, que dice mamá.)",
      "(Aliento a menta. Ahora sí: a la cama. Y que no me despierte nadie.)"],
     ["(Up, down, the back teeth... and the tongue, as Mum says.)",
      "(Minty breath. Now it's bedtime. And nobody wake me up.)"])
C(10, ["(A ver, el congelador... guisantes, hielo, más guisantes...)",
       "(¡Aquí está! Pizza de pepperoni.)"],
      ["(Let's see, the freezer... peas, ice, more peas...)",
       "(Here it is! Pepperoni pizza.)"])
C(11, ["(Al microondas.)",
       "(Ya sé que mucha gente dice que así sabe fatal, que se queda blanda...)",
       "(...pero a mí me gusta más así. Y punto.)"],
      ["(Into the microwave.)",
       "(I know a lot of people say it tastes awful that way, goes soggy...)",
       "(...but I like it better like this. End of story.)"])
C(12, ["(¡Lista!)", "(Cuidado, cuidado... que quema.)"], ["(Ready!)", "(Careful, careful... it's hot.)"])
C(13, ["(Blandita, calentita... perfecta.)",
       "(Que digan lo que quieran. Esto es alta cocina.)"],
      ["(Soft, warm... perfect.)",
       "(Let them say what they want. This is haute cuisine.)"])
C(14, ["Mamá::¿Ya está? Madre mía, si no has dejado ni las migas.",
       "Evan::Estaba buenísima.",
       "Mamá::Pues ahora, a lavarte los dientes y a la cama.",
       "Evan::Pero si no tengo sueño. He dormido todo el día.",
       "Mamá::Precisamente por eso. Mañana hay examen y no quiero verte hecho un zombi.",
       "Mamá::Venga: dientes y a dormir. Buenas noches, cariño.",
       "Evan::...Buenas noches, mamá.",
       "Mamá::Evan.",
       "Mamá::Pase lo que pase mañana, estoy orgullosa de ti. Que lo sepas."],
      ["Mum::Done already? Goodness, you haven't left a crumb.",
       "Evan::It was delicious.",
       "Mum::Right, now go brush your teeth and get to bed.",
       "Evan::But I'm not sleepy. I slept all day.",
       "Mum::Exactly why. There's an exam tomorrow and I don't want a zombie.",
       "Mum::Come on: teeth and sleep. Goodnight, sweetheart.",
       "Evan::...Goodnight, Mum.",
       "Mum::Evan.",
       "Mum::Whatever happens tomorrow, I'm proud of you. Just so you know."])
C(15, ["(¡Ahí viene! Con los faros encendidos todavía. Qué pronto es todo.)",
       "(Lleno de gente del insti, como siempre.)"],
      ["(Here it comes! Headlights still on. Everything's so early.)",
       "(Full of people from school, as usual.)"])
C(16, ["(Un sitio libre. Milagro.)",
       "(Las farolas siguen encendidas. Qué sueño, por favor...)",
       "(Ya queda poco para llegar.)"],
      ["(A free seat. A miracle.)",
       "(The streetlights are still on. I'm so sleepy, please...)",
       "(Not long till we get there.)"])
C(17, ["(Uf, lleno hasta arriba, como siempre.)",
       "(Hay un sitio libre por el medio. O puedo darme una vuelta y saludar.)"],
      ["(Ugh, packed, as always.)",
       "(There's a free seat in the middle. Or I could wander round and say hi.)"])
C(18, ["Conductor::¡Instituto Harmony! ¡Venga, chavales, abajo!",
       "(Mi parada. Allá vamos.)"],
      ["Driver::Harmony High! Come on, kids, everybody off!",
       "(My stop. Here we go.)"])
C(19, ["(Alguien ha pintado con rotulador: «Mr. Harris es un robot». Debajo: «Confirmado. Lo vi enchufarse».)",
       "(Esta es mi taquilla. Dentro, escondido al fondo...)"],
      ["(Someone's written in marker: «Mr. Harris is a robot». Underneath: «Confirmed. I saw him plug in».)",
       "(This is my locker. Inside, hidden at the back...)"])

# --- Correos del ordenador (MailApp): clave -> (es, en) ---
MAILS = {
    "MAIL_MAMA_FROM": ("Mamá", "Mum"),
    "MAIL_MAMA_SUBJECT": ("¿Estás vivo?", "Are you alive?"),
    "MAIL_MAMA_BODY": (
        "Evan, cariño, te he llamado tres veces y no lo coges.\n\nTe he dejado la cena en la nevera, solo tienes que calentarla.\n\nNo te acuestes tarde, que mañana tienes el examen y quiero que duermas.\n\nUn beso,\nMamá\n\nP.D.: Y recoge esa habitación, por favor. Que hay hojas hasta en el suelo.\nP.P.D.: Tu padre ha escrito. Hablamos mañana, ¿vale?",
        "Evan, sweetheart, I've called you three times and you don't pick up.\n\nI left your dinner in the fridge, you just need to heat it up.\n\nDon't stay up late, you've got the exam tomorrow and I want you to sleep.\n\nLove,\nMum\n\nP.S.: And tidy that room, please. There are sheets of paper all over the floor.\nP.P.S.: Your father wrote. We'll talk tomorrow, okay?"),
    "MAIL_DANI_FROM": ("Daniel", "Daniel"),
    "MAIL_DANI_SUBJECT": ("mañana qué", "tomorrow then"),
    "MAIL_DANI_BODY": (
        "tío, ¿mañana vienes o qué? te guardo sitio al fondo como siempre\n\nPOR CIERTO: Harris dijo que en el examen del viernes entra TODO el tema 5. todo. hasta lo de los sistemas de ecuaciones\n\nánimo jajaja\n\npd: me debes la revancha al tres en raya. el bot ese no cuenta\npd2: si mañana tienes un mal día, me avisas. en serio. no me hagas el héroe",
        "dude, are you coming tomorrow or what? i'll save you a seat at the back like always\n\nBTW: Harris said the Friday exam covers ALL of unit 5. all of it. even the systems of equations\n\nchin up lol\n\nps: you owe me a rematch at noughts and crosses. that bot doesn't count\nps2: if tomorrow's a bad day, tell me. seriously. don't play the hero"),
    "MAIL_PROFE_FROM": ("Mr. Harris", "Mr. Harris"),
    "MAIL_PROFE_SUBJECT": ("Recordatorio: examen del viernes", "Reminder: Friday's exam"),
    "MAIL_PROFE_BODY": (
        "Buenos días a todos:\n\nOs recuerdo que el examen final de Matemáticas será este viernes, a primera hora.\n\nTraed calculadora y bolígrafo azul o negro. No se podrá usar el móvil. No, tampoco «solo para mirar la hora».\n\nHe preparado el examen con ilusión. Os aviso de que es una ilusión muy particular.\n\nUn saludo,\nMr. Harris\nDepartamento de Matemáticas",
        "Good morning all:\n\nA reminder that the final Maths exam will be this Friday, first thing.\n\nBring a calculator and a blue or black pen. Mobile phones are not allowed. No, not even «just to check the time».\n\nI've prepared the exam with enthusiasm. Be warned it's a very particular kind of enthusiasm.\n\nRegards,\nMr. Harris\nMaths Department"),
    "MAIL_SECRETARIA_FROM": ("Secretaría", "Admin Office"),
    "MAIL_SECRETARIA_SUBJECT": ("Horario de mañana", "Tomorrow's schedule"),
    "MAIL_SECRETARIA_BODY": (
        "Estimadas familias y alumnado:\n\nOs recordamos que mañana las clases comienzan a las 8:15 con normalidad.\n\nLa biblioteca permanecerá abierta durante el recreo para quien quiera estudiar.\n\nAtentamente,\nSecretaría del centro",
        "Dear families and students:\n\nA reminder that tomorrow classes start at 8:15 as usual.\n\nThe library will stay open during break for anyone who wants to study.\n\nSincerely,\nThe school office"),
    "MAIL_SPAM_FROM": ("PixelPlay Store", "PixelPlay Store"),
    "MAIL_SPAM_SUBJECT": ("¡OFERTAS DE OTOÑO! Hasta -80 %", "AUTUMN SALE! Up to -80 %"),
    "MAIL_SPAM_BODY": (
        "¡Tu lista de deseados está de rebajas!\n\n> «Cozy Farm Days» ...... -60 %\n> «Neon Drift 2» .......... -75 %\n> «Dungeon of Doom IV» ... -80 %\n\nPorque te mereces un descanso. (Aunque tengas un examen el viernes.)\n\nPara darte de baja, pulsa aquí. O no.",
        "Your wishlist is on sale!\n\n> «Cozy Farm Days» ...... -60 %\n> «Neon Drift 2» .......... -75 %\n> «Dungeon of Doom IV» ... -80 %\n\nBecause you deserve a break. (Even with an exam on Friday.)\n\nTo unsubscribe, click here. Or don't."),
    "MAIL_PAPA_FROM": ("Papá", "Dad"),
    "MAIL_PAPA_SUBJECT": ("Perdona, campeón", "Sorry, champ"),
    "MAIL_PAPA_BODY": (
        "Evan:\n\nEscribo desde el ordenador del trabajo, porque el móvil se me ha roto y aquí no hay quien me lo arregle.\n\nEsta semana no llego a casa. Lo siento. Sé que lo he dicho muchas veces y que cada vez suena peor.\n\nTe he oído más de lo que crees. Cuídate, cuida de mamá y no te rindas con las mates, que se te dan mejor de lo que piensas.\n\nUn abrazo enorme,\nPapá\n\nP.D.: Si te escribo por aquí es que el móvil sigue roto, no que me haya olvidado de vosotros.",
        "Evan:\n\nI'm writing from the office computer, because my phone broke and nobody here can fix it.\n\nI won't make it home this week. I'm sorry. I know I've said it many times and it sounds worse each time.\n\nI hear you more than you think. Look after yourself, look after Mum and don't give up on maths, you're better at it than you think.\n\nA huge hug,\nDad\n\nP.S.: If I'm writing from here it's because the phone is still broken, not because I've forgotten you."),
}
MAIL_TIMES = {"papa": "06:47"}

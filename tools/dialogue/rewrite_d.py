# -*- coding: utf-8 -*-
"""Textos de la escena del examen (EX_*) y retoques de la secuencia posterior (PX_DANIEL/CHLOE). Escribe en docs/textos.csv.
Uso: python tools/dialogue/rewrite_d.py   (desde la raíz del proyecto). Idempotente."""
import csv

EX = {
    "EX_ENTRANCE_L1": (
        ["Daniel::Uf. Justo a tiempo. Mira qué caras: parece un velatorio.",
         "Evan::Es un examen de mates. Es un velatorio.",
         "Daniel::Siéntate en nuestro sitio antes de que llegue Harris. Los del medio, como siempre."],
        ["Daniel::Phew. Just in time. Look at those faces: it's like a wake.",
         "Evan::It's a maths exam. It is a wake.",
         "Daniel::Sit in our spot before Harris arrives. The middle ones, as always."]),
    "EX_ENTRANCE_L2": (
        ["Daniel::Uf. Justo a tiempo. Mira qué caras: parece un velatorio.",
         "Evan::Un velatorio. Lo sé.",
         "Daniel::...Oye, hoy me terminas las frases. Me estás poniendo nervioso.",
         "Evan::Siéntate. Ya te lo explicaré. Si me lo creo yo."],
        ["Daniel::Phew. Just in time. Look at those faces: it's like a wake.",
         "Evan::A wake. I know.",
         "Daniel::...Hey, you're finishing my sentences today. You're making me nervous.",
         "Evan::Sit down. I'll explain later. If I believe it myself."]),
    "EX_SEATED_L1": (
        ["Daniel::Oye. Si me quedo en blanco, tose dos veces.",
         "Evan::¿Y eso de qué te sirve?",
         "Daniel::De nada. Pero me sentiré acompañado."],
        ["Daniel::Hey. If I blank out, cough twice.",
         "Evan::And what good does that do you?",
         "Daniel::None. But I'll feel accompanied."]),
    "EX_SEATED_L2": (
        ["Daniel::Oye. Si me quedo en blanco, tose dos veces.",
         "Evan::No te servirá de nada. Pero te sentirás acompañado.",
         "Daniel::...Vale. Ahora sí me das miedo de verdad."],
        ["Daniel::Hey. If I blank out, cough twice.",
         "Evan::It won't help. But you'll feel accompanied.",
         "Daniel::...Okay. Now you really do scare me."]),
    "EX_TEACHER_L1": (
        ["Mr. Harris::Buenos días. Silencio. Más silencio. Ese silencio me vale.",
         "Mr. Harris::Hoy es el examen final. Y no, no se puede ir al baño. Ni «es una emergencia». Tampoco.",
         "Mr. Harris::La dirección quiere «aprendizaje dinámico». Así que este año se contesta a ritmo.",
         "Mr. Harris::Las respuestas bajan por la hoja. Cuando crucen la línea roja, pulsáis su flecha: ← ↓ ↑ → o A S W D.",
         "Mr. Harris::Justo a tiempo, puntúa entero. Tarde o temprano, puntúa menos. Aporrear teclas resta.",
         "Mr. Harris::Y las respuestas con cola se mantienen pulsadas hasta el final. Subrayen con ganas.",
         "Evan::(...¿Esto es legal?)",
         "Mr. Harris::Bolígrafos arriba. Móviles abajo. Podéis empezar."],
        ["Mr. Harris::Good morning. Silence. More silence. That silence will do.",
         "Mr. Harris::Today is the final exam. And no, you can't go to the toilet. Not even «it's an emergency». That neither.",
         "Mr. Harris::Management wants «dynamic learning». So this year you answer to the beat.",
         "Mr. Harris::The answers slide down the sheet. When they cross the red line, press their arrow: ← ↓ ↑ → or A S W D.",
         "Mr. Harris::Right on time scores full. Early or late scores less. Mashing keys subtracts.",
         "Mr. Harris::And answers with a tail are held down until the end. Underline with gusto.",
         "Evan::(...Is this legal?)",
         "Mr. Harris::Pens up. Phones down. You may begin."]),
    "EX_TEACHER_L2": (
        ["Mr. Harris::Buenos días. Silencio. Más silencio. Ese silencio me vale.",
         "Evan::(Ahora dirá lo del baño. Y lo del aprendizaje dinámico.)",
         "Mr. Harris::Y no, no se puede ir al baño. Ni «es una emergencia». Tampoco.",
         "Evan::(Las flechas, la línea roja, el ritmo. Me lo sé de memoria.)",
         "Mr. Harris::Bolígrafos arriba. Móviles abajo. Podéis empezar."],
        ["Mr. Harris::Good morning. Silence. More silence. That silence will do.",
         "Evan::(Now he'll say the toilet thing. And the dynamic learning thing.)",
         "Mr. Harris::And no, you can't go to the toilet. Not even «it's an emergency». That neither.",
         "Evan::(The arrows, the red line, the beat. I know it by heart.)",
         "Mr. Harris::Pens up. Phones down. You may begin."]),
    "EX_GRADE_T0_L1": (
        ["Mr. Harris::Evan... un {nota}. He repasado el examen tres veces buscando la trampa.",
         "Daniel::¡¿UN {nota}?! ¿Quién eres y qué has hecho con mi amigo?",
         "Evan::No lo sé. Las flechas me hablaban.",
         "Daniel::Vale, a partir de hoy toso yo y contestas tú.",
         "Daniel::Esto hay que celebrarlo. Invitas tú, genio."],
        ["Mr. Harris::Evan... a {nota}. I've gone over the exam three times looking for the trick.",
         "Daniel::A {nota}?! Who are you and what have you done with my friend?",
         "Evan::I don't know. The arrows were talking to me.",
         "Daniel::Fine, from now on I cough and you answer.",
         "Daniel::This calls for a celebration. You're paying, genius."]),
    "EX_GRADE_T1_L1": (
        ["Mr. Harris::Un {nota}. Muy digno. No lo estropee celebrándolo.",
         "Daniel::¡Un {nota}! Mírate, casi pareces una persona responsable.",
         "Evan::No te acostumbres.",
         "Daniel::Tu madre va a llorar. De la buena manera, por una vez."],
        ["Mr. Harris::A {nota}. Very decent. Don't spoil it by celebrating.",
         "Daniel::A {nota}! Look at you, you almost seem like a responsible person.",
         "Evan::Don't get used to it.",
         "Daniel::Your mum's going to cry. The good kind, for once."]),
    "EX_GRADE_T2_L1": (
        ["Mr. Harris::Un {nota}. Aprobado. La estadística le debe un favor.",
         "Daniel::Un {nota}. El número de los supervivientes.",
         "Evan::He sudado cada décima.",
         "Daniel::Un aprobado es un aprobado. Lo que sobra es esfuerzo desperdiciado."],
        ["Mr. Harris::A {nota}. A pass. Statistics owes you a favour.",
         "Daniel::A {nota}. The survivors' number.",
         "Evan::I sweated every tenth of it.",
         "Daniel::A pass is a pass. Anything extra is wasted effort."]),
    "EX_GRADE_T3_L1": (
        ["Mr. Harris::Un {nota}, Evan. Venga a verme. Y traiga a alguien que sepa sumar.",
         "Daniel::...Un {nota}.",
         "Evan::No digas nada.",
         "Daniel::Iba a decir que, mirándolo bien, tiene una forma muy bonita.",
         "Evan::Mi madre me va a matar.",
         "Evan::(Y a papá se lo contarán por correo. Perfecto.)",
         "Daniel::Tranquilo. Hay recuperación en junio. Estudiamos juntos... o algo parecido a estudiar."],
        ["Mr. Harris::A {nota}, Evan. Come and see me. And bring someone who can add up.",
         "Daniel::...A {nota}.",
         "Evan::Don't say anything.",
         "Daniel::I was going to say that, looking at it, it has a very pretty shape.",
         "Evan::My mum's going to kill me.",
         "Evan::(And Dad will hear about it by email. Perfect.)",
         "Daniel::Relax. There's a resit in June. We'll study together... or something like studying."]),
    "EX_FAREWELL_L1": (["Daniel::Anda, levanta. Que huele a examen y me agobio."],
                       ["Daniel::Come on, get up. It smells of exam in here and I'm stressing."]),
    "EX_DANIEL_AFTER_T0_L1": (["Daniel::Un {nota}. Te voy a pedir un autógrafo antes de que se te suba."],
                              ["Daniel::A {nota}. I'm going to ask for an autograph before it goes to your head."]),
    "EX_DANIEL_AFTER_T1_L1": (["Daniel::Un {nota}, ¿eh? Hoy te dejo presumir cinco minutos."],
                              ["Daniel::A {nota}, eh? Today I'll let you show off for five minutes."]),
    "EX_DANIEL_AFTER_T2_L1": (["Daniel::Aprobado. Salgamos antes de que lo recalcule."],
                              ["Daniel::A pass. Let's leave before he recalculates."]),
    "EX_DANIEL_AFTER_T3_L1": (["Daniel::Eh. Es solo un número. Un número muy bajito, pero solo uno."],
                              ["Daniel::Hey. It's just a number. A very low number, but just one."]),
    "EX_DANIEL_REPEAT": (["Daniel::¿Nos vamos? La puerta está justo ahí."], ["Daniel::Shall we go? The door's right there."]),
    "EX_HARRIS_AFTER_T0_L1": (["Mr. Harris::Sigo sin encontrar la trampa. La seguiré buscando."],
                              ["Mr. Harris::I still can't find the trick. I'll keep looking."]),
    "EX_HARRIS_AFTER_T1_L1": (["Mr. Harris::Un trabajo correcto. En mi idioma, eso es un abrazo."],
                              ["Mr. Harris::A correct piece of work. In my language, that's a hug."]),
    "EX_HARRIS_AFTER_T2_L1": (["Mr. Harris::Un cinco es un cero con ambición. Piénselo."],
                              ["Mr. Harris::A five is a zero with ambition. Think about it."]),
    "EX_HARRIS_AFTER_T3_L1": (["Mr. Harris::La recuperación es el 14 de junio. Apúntela. No en la mano."],
                              ["Mr. Harris::The resit is on 14 June. Write it down. Not on your hand."]),
}


def split(prefix, es, en):
    return [(f"{prefix}_{n:02d}", a, b) for n, (a, b) in enumerate(zip(es, en), 1)] if len(es) > 1 or prefix.endswith(("L1", "L2")) else [(prefix, es[0], en[0])]


rows = []
for prefix, (es, en) in EX.items():
    assert len(es) == len(en), prefix
    if prefix in ("EX_DANIEL_REPEAT",):
        rows.append((prefix, es[0], en[0]))
    elif prefix.startswith(("EX_DANIEL_AFTER_T", "EX_HARRIS_AFTER_T")):
        rows.append((prefix.replace("_L1", ""), es[0], en[0]))
    else:
        rows += [(f"{prefix}_{n:02d}", a, b) for n, (a, b) in enumerate(zip(es, en), 1)]

PX = {
    "PX_DANIEL_L1": (
        ["Daniel::Oye, ¿qué pusiste en la tres? Yo puse «B» y un poco de fe.",
         "Evan::Yo puse «la x vale cinco». Con mucha seguridad.",
         "Daniel::A mí me salió que la x no existe. Y que el profe tampoco.",
         "Evan::Estamos suspendidos, ¿verdad?",
         "Daniel::Qué va. Estamos «en revisión». Suena mejor.",
         "Daniel::Y si suspendemos, suspendemos juntos. Para eso están los amigos.",
         "Evan::...Eso no me lo esperaba de ti.",
         "Daniel::Ya, yo tampoco. No se lo cuentes a nadie."],
        ["Daniel::Hey, what did you put for number three? I put «B» and a bit of faith.",
         "Evan::I put «x is five». Very confidently.",
         "Daniel::I got that x doesn't exist. And neither does the teacher.",
         "Evan::We've failed, haven't we?",
         "Daniel::No way. We're «under review». Sounds better.",
         "Daniel::And if we fail, we fail together. That's what friends are for.",
         "Evan::...I didn't expect that from you.",
         "Daniel::Yeah, me neither. Don't tell anyone."]),
    "PX_DANIEL_L2": (
        ["Evan::Déjame adivinar: tú pusiste «B» y un poco de fe.",
         "Daniel::...¿Cómo lo sabes? ¿Me has copiado?",
         "Evan::Y ahora dirás que la x no existe. Y que el profe tampoco.",
         "Daniel::¡Tío! ¿Qué te pasa hoy? Me das miedo.",
         "Evan::(Juraría que ya he hecho este examen. Que ya he tenido esta conversación.)",
         "Daniel::Oye, en serio. Estás pálido. ¿Pasa algo en casa?",
         "Evan::...No sé cómo explicártelo. Ni yo me lo creo.",
         "Daniel::Pues explícamelo mal. Pero explícamelo. Para eso estoy.",
         "Evan::Luego. Cuando lo entienda yo.",
         "Daniel::Vale. Y mientras, tranqui: no estamos suspendidos. Estamos «en revisión».",
         "Evan::Claro. «En revisión»."],
        ["Evan::Let me guess: you put «B» and a bit of faith.",
         "Daniel::...How do you know? Did you copy me?",
         "Evan::And now you'll say x doesn't exist. And neither does the teacher.",
         "Daniel::Dude! What's wrong with you today? You're scaring me.",
         "Evan::(I could swear I've already taken this exam. Had this conversation.)",
         "Daniel::Hey, seriously. You're pale. Is something up at home?",
         "Evan::...I don't know how to explain it. I don't believe it myself.",
         "Daniel::Then explain it badly. But explain it. That's what I'm here for.",
         "Evan::Later. When I understand it myself.",
         "Daniel::Okay. And meanwhile, relax: we haven't failed. We're «under review».",
         "Evan::Sure. «Under review»."]),
    "PX_CHLOE_L1": (
        ["Chloe::Llevo diez minutos buscando mi taquilla. Jurarías que era esta.",
         "Evan::¿Has probado a mirar el número?",
         "Chloe::Sí. Y tampoco. Los números están para confundir.",
         "Chloe::Y ojo con los del fondo. Brock lleva toda la mañana buscando a alguien con quien desahogarse.",
         "Evan::Qué alegría. Gracias por el aviso."],
        ["Chloe::I've been looking for my locker for ten minutes. You'd swear it was this one.",
         "Evan::Have you tried looking at the number?",
         "Chloe::Yes. Nothing. Numbers are there to confuse you.",
         "Chloe::And watch out for the ones at the back. Brock's been looking all morning for someone to take it out on.",
         "Evan::Great. Thanks for the warning."]),
    "PX_CHLOE_REPEAT_L1": (["Chloe::Si ves una taquilla con una pegatina de gato, avísame. Y cuidado con Brock."],
                           ["Chloe::If you see a locker with a cat sticker, tell me. And watch out for Brock."]),
    "PX_CHLOE_L2": (
        ["Chloe::Otra vez tú por aquí. ¿Me sigues?",
         "Evan::Es un pasillo. Pasa todo el mundo.",
         "Chloe::Pues hoy te veo más raro de lo normal.",
         "Evan::Hoy me ha pasado algo muy raro. Mejor no preguntes.",
         "Chloe::...Vale. Pero si quieres contármelo luego, yo no muerdo. Mucho."],
        ["Chloe::You again. Are you following me?",
         "Evan::It's a corridor. Everyone passes through.",
         "Chloe::Well, you seem weirder than usual today.",
         "Evan::Something really strange happened to me today. Better not ask.",
         "Chloe::...Okay. But if you want to tell me later, I don't bite. Much."]),
    "PX_CHLOE_REPEAT_L2": (["Chloe::Me preocupas, Evan. Hoy más que nunca."], ["Chloe::You worry me, Evan. Today more than ever."]),
}
for prefix, (es, en) in PX.items():
    assert len(es) == len(en), prefix
    if prefix.startswith("PX_CHLOE_REPEAT"):
        rows.append((prefix + "_01", es[0], en[0]))
    else:
        rows += [(f"{prefix}_{n:02d}", a, b) for n, (a, b) in enumerate(zip(es, en), 1)]

p = "docs/textos.csv"
with open(p, encoding="utf-8", newline="") as f:
    old = list(csv.reader(f))
new_prefixes = ("EX_", "PX_DANIEL_L1_", "PX_DANIEL_L2_", "PX_CHLOE_")
body = [r for r in old[1:] if r and not r[0].startswith(new_prefixes)]
with open(p, "w", encoding="utf-8", newline="") as f:
    w = csv.writer(f, lineterminator="\n")
    w.writerow(old[0]); w.writerows(body); w.writerows(rows)
print("filas añadidas:", len(rows))

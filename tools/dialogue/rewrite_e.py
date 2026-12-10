# -*- coding: utf-8 -*-
"""Objetos del inventario (assets/items/*.tres): nombre, descripción y textos de recoger/ver como claves ITEM_*.
Reescribe los .tres y añade filas a docs/textos.csv. Idempotente. Uso: python tools/dialogue/rewrite_e.py"""
import csv, re

ITEMS = {
    "broken_phone": {
        "name": ("Móvil roto", "Broken phone"),
        "desc": ("Mi móvil. Se me cayó por la ventana de clase por hacer el imbécil delante de todos. La pantalla es una telaraña y ya no enciende. Lo escondí en mi taquilla para que mamá no se enterara.",
                 "My phone. It fell out of the classroom window while I was playing the fool in front of everyone. The screen is a spiderweb and it won't turn on. I hid it in my locker so Mum wouldn't find out."),
        "pick": (["(Ahí está. Lo escondí en la taquilla para que mamá no lo viera.)",
                  "(Mi móvil. O lo que queda de él.)",
                  "(Se me cayó por la ventana de clase por hacer el imbécil delante de todos.)",
                  "(Tres pisos. La pantalla parece una telaraña y ya no enciende ni de broma.)",
                  "(Mamá no lo sabe. Y con papá sin poder llamar, no pienso darle otra preocupación.)"],
                 ["(There it is. I hid it in the locker so Mum wouldn't see.)",
                  "(My phone. Or what's left of it.)",
                  "(It fell out of the classroom window while I was playing the fool in front of everyone.)",
                  "(Three floors. The screen's a spiderweb and it won't turn on at all.)",
                  "(Mum doesn't know. And with Dad unable to call, I'm not giving her another worry.)"]),
        "view": (["(Mi pobre móvil. Tres pisos de caída libre.)",
                  "(La próxima vez, el imbécil lo hago con las manos vacías.)"],
                 ["(My poor phone. Three floors of free fall.)",
                  "(Next time I'll play the fool empty-handed.)"]),
    },
    "frozen_pizza": {
        "name": ("Pizza congelada", "Frozen pizza"),
        "desc": ("Pepperoni. Del congelador, directa a la cena. Mamá dice que al horno; yo digo que al microondas.",
                 "Pepperoni. From the freezer, straight to dinner. Mum says oven; I say microwave."),
        "pick": (["(Pizza de pepperoni. La cena de los campeones.)"], ["(Pepperoni pizza. Dinner of champions.)"]),
        "view": (["(Congelada como una piedra... pero en cuanto pase por el microondas, quedará así.)",
                  "(Mi obra maestra.)"],
                 ["(Frozen like a rock... but once it's been in the microwave, it'll look like this.)",
                  "(My masterpiece.)"]),
    },
    "holo_card": {
        "name": ("Carta de Churrosaur", "Churrosaur card"),
        "desc": ("Churrosaur, 50 PS, tipo planta. Es del juego de cartas más famoso del mundo. Dicen que dentro de unos años podría valer un dineral.",
                 "Churrosaur, 50 HP, grass type. From the most famous card game in the world. They say it could be worth a fortune in a few years."),
        "pick": (["(¡Mi carta de Churrosaur! ¿Qué hacía aquí, en la mesita, debajo del mando?)",
                  "(Es del juego de cartas más famoso del mundo. Media clase mataría por tenerla.)",
                  "(Dicen que estas cartas valen una fortuna con los años. A lo mejor algún día me paga la universidad.)",
                  "(Mejor la guardo bien. Sin doblar las esquinas.)"],
                 ["(My Churrosaur card! What was it doing here on the table, under the controller?)",
                  "(From the most famous card game in the world. Half the class would kill for it.)",
                  "(They say these cards are worth a fortune over time. Maybe one day it'll pay for university.)",
                  "(Better keep it safe. No bent corners.)"]),
        "view": (["(Churrosaur. Mira qué cara de no haber hecho nada en su vida...)",
                  "(Dentro de unos años, esto vale una fortuna. Seguro. Casi seguro.)"],
                 ["(Churrosaur. Look at that face of someone who's never done anything...)",
                  "(In a few years this is worth a fortune. For sure. Almost for sure.)"]),
    },
    "math_homework": {
        "name": ("Deberes de mates", "Maths homework"),
        "desc": ("Mates, tema 5. Tres ejercicios hechos y tres en blanco. Arriba, en rojo: EXAMEN VIERNES, IMPORTANTE.",
                 "Maths, unit 5. Three exercises done and three blank. At the top, in red: EXAM FRIDAY, IMPORTANT."),
        "pick": (["(Los deberes de mates. A medias, pero ahí están.)"], ["(The maths homework. Half done, but there it is.)"]),
        "view": (["(«Mates, tema 5». Tres con su tic verde y tres en blanco.)",
                  "(Daniel me los va a pedir. Seguro.)"],
                 ["(«Maths, unit 5». Three with a green tick and three blank.)",
                  "(Daniel's going to ask to copy them. For sure.)"]),
    },
    "school_backpack": {
        "name": ("Mochila", "Backpack"),
        "desc": ("Mi mochila azul de siempre. Lleva el estuche, el libro de mates y un llavero que ya no se ve de lo gastado.",
                 "My usual blue backpack. It carries the pencil case, the maths book and a keyring so worn you can't see it anymore."),
        "pick": (["(Mi mochila. Pesa más de lo que debería.)"], ["(My backpack. It weighs more than it should.)"]),
        "view": (["(La mochila azul. Con el estuche, el libro de mates y poco más.)",
                  "(Y un bocadillo aplastado. Seguro.)"],
                 ["(The blue backpack. With the pencil case, the maths book and not much else.)",
                  "(And a squashed sandwich. For sure.)"]),
    },
    "stiff_sock": {
        "name": ("Calcetín tieso", "Stiff sock"),
        "desc": ("Un calcetín que lleva toda la vida ahí. Lo uso para limpiarme y siempre me olvido de lavarlo.",
                 "A sock that's been there forever. I use it for wiping up and always forget to wash it."),
        "pick": (["(Joder, mi calcetín.)",
                  "(Mi fiel compañero de fatigas. Y yo, prometiendo lavarlo desde hace meses.)",
                  "(Debería meterlo en la lavadora de una vez... antes de que lo vea mi madre.)"],
                 ["(Damn, my sock.)",
                  "(My faithful companion. And me, promising to wash it for months.)",
                  "(I should put it in the washing machine once and for all... before Mum sees it.)"]),
        "view": (["(El calcetín tieso. Cruje si lo doblas.)", "(Si mamá lo ve, me mata.)"],
                 ["(The stiff sock. It crunches if you fold it.)", "(If Mum sees it, she'll kill me.)"]),
    },
}

rows = []
for item_id, d in ITEMS.items():
    up = item_id.upper()
    path = f"assets/items/{item_id}.tres"
    s = open(path, encoding="utf-8").read()
    rows.append((f"ITEM_{up}_NAME", *d["name"]))
    rows.append((f"ITEM_{up}_DESC", *d["desc"]))
    s = re.sub(r'^display_name = .*$', f'display_name = "ITEM_{up}_NAME"', s, flags=re.M)
    s = re.sub(r'^description = .*$', f'description = "ITEM_{up}_DESC"', s, flags=re.M)
    for field, tag in (("pickup_lines", "pick"), ("view_lines", "view")):
        es, en = d[tag]
        keys = []
        for n, (a, b) in enumerate(zip(es, en), 1):
            keys.append(f"ITEM_{up}_{tag.upper()}_{n:02d}")
            rows.append((keys[-1], a, b))
        s = re.sub(rf'^{field} = .*$', f'{field} = PackedStringArray(' + ", ".join(f'"{k}"' for k in keys) + ')', s, flags=re.M)
    open(path, "w", encoding="utf-8", newline="").write(s)

p = "docs/textos.csv"
with open(p, encoding="utf-8", newline="") as f:
    old = list(csv.reader(f))
body = [r for r in old[1:] if r and not r[0].startswith("ITEM_")]
with open(p, "w", encoding="utf-8", newline="") as f:
    w = csv.writer(f, lineterminator="\n")
    w.writerow(old[0]); w.writerows(body); w.writerows(rows)
print("filas:", len(rows))

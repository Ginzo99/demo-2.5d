# Historia — Demo Narrativa 2.5D

> Documento de referencia para diálogos, textos de objetos y eventos. Lo marcado con **[POR DEFINIR]** son huecos que el autor aún no ha rellenado: no inventar nada ahí sin confirmarlo.
> Todo lo demás está sacado de lo que ya existe en el juego.

## Sinopsis general
Evan es un adolescente de instituto que vive con su madre. Su padre trabaja fuera del país y casi nunca está en casa. El juego sigue un día corriente (que no lo es tanto) que arranca de madrugada y termina en el examen final de mates. Tono cotidiano, con humor seco y un fondo de nostalgia y ausencia.

**[POR DEFINIR]** Premisa de fondo de la historia completa (qué hace especial este día / qué se esconde detrás).

## Personajes principales

### Evan (protagonista)
- Adolescente, perezoso con los deberes, sarcástico en voz baja. Sus pensamientos van entre paréntesis: «(Luego. Seguro que luego.)».
- Lleva zapatillas rojas, camiseta blanca y vaqueros oscuros.

### Mamá
- Cariñosa, mandona y con sentido del humor; grita desde abajo para meterle prisa.
- Habla de su marido con resignación: «Se pasa el día trabajando para que no nos falte de nada».

### Daniel
- Mejor amigo de Evan, algo más alto que él, rubio con camisa de cuadros. Lo espera para ir al instituto y después le acompaña por los pasillos y a clase.
- Habla directo y de buen rollo: «¿Vas a entrar o qué? Que se nos hace tarde».
- Bromista, carismatico, con sentido del humor.

### Papá
- No aparece en persona. Trabaja fuera; deja su chubasquero amarillo en el perchero. Sale en la foto de la playa del salón.

### Resto del reparto
- **Mr. Harris**: profesor de mates. Seco: «Ahora no». Coche rojo que lava cada domingo.
- **Lily**: compañera aplicada y rara, hace estiramientos antes del examen.
- **Marcus**: juega al móvil en el pasillo.
- **Pablo (Chris) y Sara (Sarah)**, **Chloe**: alumnos en la puerta del instituto.
- **Pasajeros del bus** (Jade, Mike, Riley, Emma, Brandon) y el conductor.
- **Michi**: el gato, con cuadro propio en casa. **Capitán**: el patito de goma del baño.

## Capítulo 1 — «Viernes otra vez»
**Premisa del capítulo:** Evan vive un día corriente lleno de situaciones absurdas, pero al acostarse descubre que está atrapado en un bucle temporal repitiendo exactamente el mismo viernes (marcado en rojo en el calendario de la cocina).

### Estructura por actos
1. **Acto 1 — El día original (Jugable):**
   - **Mañana (Casa y llegada):** despertar en la habitación → pasillo y baño → salón/cocina (tele con la paloma, foto de la playa, charla con mamá) → desayuno y mochila → calle y autobús → entrada del *Instituto Los Álamos* (Daniel, alumnos) → pasillo (Lily, Marcus) → aula (examen de mates con minijuego de ritmo).
   - **Después del examen (Pasillos del instituto):** salida comentando respuestas con Daniel y Chloe → timo de Marcus con las soluciones → emboscada del matón y su compinche junto a las taquillas (combate por turnos parodia de Pokémon que no es posible ganar interrumpido por Mr. Harris).
   - **Última hora en el aula y salida:** Mr. Harris manda a Evan y Daniel recoger los pupitres y borrar la pizarra con luz de tarde (pista visual en un pupitre) → salida por la fachada del instituto (Pablo y Sara en la puerta).
   - **Atardecer y noche (Vuelta a casa):** recado rápido en la tienda del barrio (pan y leche) → despedida de Daniel con un breve fallo visual/sonoro (*glitch* sutil) → cena con mamá (comenta que papá tiene el móvil roto y solo pudo avisar por correo desde el trabajo), vistazo al calendario de la cocina (viernes en rojo) y a dormir. Fundido a negro.

2. **Acto 2 — Primera repetición: «¿Un déjà vu?» (Jugable, con variaciones):**
   - Evan despierta exactamente igual. Cree que se ha vuelto a quedar dormido o que el día anterior fue un sueño muy real (`«(Qué rayada... juraría que ya he hecho ese examen.)»`).
   - Todo se repite al milímetro: los gritos de mamá, la paloma en la tele, los pasajeros del bus, las bromas de Daniel, la emboscada del matón (donde Evan ya sabe qué ataques va a usar) y el comentario de mamá en la cena sobre el móvil roto de papá.
   - Tras volver a casa y acostarse nervioso, espera que por fin llegue el sábado.

3. **Acto 3 — Atrapado (Cinemática rápida no jugable + Desenlace):**
   - **Bucle 3 (Rápido):** montaje cinemático de 12-15s pasando por cama → cocina → examen → interfaz de combate Pokémon → vuelta a casa. Evan observa en silencio con incredulidad.
   - **Bucle 4 (Más rápido):** cortes de 1-2s encadenando los mismos momentos con efectos sonoros acelerados.
   - **Bucle 5 (Frenético):** destellos de menos de 0,5s hasta cortar a negro con el sonido del despertador.
   - **Desenlace (Bucle 6):** Evan despierta sentado en la cama respirando agitado. Todo sigue idéntico y vuelve a escucharse el mismo grito de su madre desde abajo. Asume que no es un sueño: `«(Esto no es un sueño... estoy atrapado en el mismo día.)»`. Corte a negro: **Fin del Capítulo 1**.

**Estado del mundo (`SaveManager`):** incluir `loop_count: int = 1` además de las banderas de progreso (`woke_up`, `backpack_ready`, `breakfast_done`, `school_open`, `school_friend_met`, `bully_defeated`) para alternar los diálogos y reacciones entre el Acto 1 (`loop_count == 1`) y el Acto 2 (`loop_count == 2`).

**Inconsistencia a revisar:** en el pasillo, un texto dice que papá «se ha vuelto a quedar dormido con las noticias», pero mamá dice que no viene esta semana.

## Capítulos 2 y 3 (Futuro)
**[POR DEFINIR]** Hacia dónde va la historia. Hilos ya abiertos que habría que cerrar: la ausencia del padre, el día marcado en rojo en el calendario de la cocina y la amistad con Daniel.

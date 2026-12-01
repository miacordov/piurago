# Guía visual del frontend (referencia para Flutter)

Fuente: prototipo de Lovable "Piura Routes Planner" (repo `piura-route-buddy`, app https://piura-route-buddy.lovable.app). Las capturas están en `capturas/` (1366 x 768 px a 1x). Los valores de color y tamaño están **medidos sobre esas capturas**; los marcados "(código)" salen del CSS del repo exportado.

El prototipo es solo diseño: todo es simulado, el mapa es una ilustración y las 9 líneas y sus ETAs son inventados. La app real usa los datos del backend.

## Propósito

Buscar rutas, encontrar transporte a tiempo y ver reportes de tráfico, para poder tomar otra línea que lleve al mismo lugar por otro camino si una ruta está muy congestionada.

## Flujo

1. Inicio de sesión
2. Activa tu ubicación
3. Rutas (buscar tu línea)
4. Mapa: eliges a dónde ir, ves la ruta y seleccionas "Estoy a bordo"
5. Eliges el paradero de bajada
6. Viaje en vivo: la misma guía paso a paso; compartir el GPS es opcional (opt-in) y se activa en el paso "Vas a bordo"
7. Viaje finalizado (resumen con la duración real)
8. Congestión (dashboard alimentado por los viajes confirmados)

Navegación (`lib/features/shell/`): tres secciones, **Mapa**, **Líneas** y **Congestión**.
- En pantallas anchas (760 px o más): barra lateral y barra superior ("Piura, Perú" como etiqueta, "Modo demostración" y el avatar).
- En el celular: barra superior con el logo y el avatar, y **barra de navegación inferior** (`NavigationBar` de Material 3) con la sección activa resaltada. Ya no hay menú desplegable (Drawer). Captura: `capturas-app/p8-celular-mapa-barra-inferior.png`.
- **Cambiar de sección no pierde lo que estabas haciendo.** Las tres secciones viven en un solo `ShellPrincipal` (un `IndexedStack`): una búsqueda de viaje sigue ahí al ir a Líneas y volver. Cada sección se construye la primera vez que se visita. Mientras está oculta, sus animaciones y la consulta de buses en vivo se pausan (`TickerMode`). "Ver en mapa" de una línea, "Planificar viaje" y "Ver mapa" de la congestión usan `abrirMapa`.

**Cuenta** (avatar arriba a la derecha):
- El avatar muestra el ícono de pasajero para el anónimo y las **iniciales** del correo para el registrado ("ana.torres@…" → "AT").
- Al tocarlo se abre un menú: un desplegable en escritorio y una hoja inferior en el celular. Capturas: `capturas-app/p8-celular-cuenta-anonima.png` y `capturas-app/p8-escritorio-cuenta-registrada.png`. El menú tiene:
  - "Pasajero anónimo" o el correo;
  - "Iniciar sesión / Crear cuenta" para el anónimo, o "Cerrar sesión" para el registrado, que vuelve a una sesión anónima y al mapa;
  - "Mis insignias": el registrado ve una hoja con sus puntos ("40 puntos", "4 viajes compartiendo tu ubicación") y cada insignia con su ícono (medalla verde si la obtuvo, candado si no) y una barra de avance "4 de 10". El lector de pantalla lee "Guía de la RD-10: 4 de 10". **No hay ranking ni comparación con otros.** El anónimo recibe la invitación "Crea tu cuenta gratis para ganar insignias cuando compartes tus viajes";
  - "Tu mes en PiuraGo" (`lib/features/viaje/tu_mes.dart`): el registrado ve una hoja "Tu noviembre en PiuraGo" con cuatro cifras en recuadros celestes (viajes, tiempo en combi como "7 h 50 min", días con viaje y puntos), "Tu línea: RD-10", "Tu destino más frecuente: UTP", cuántos viajes compartió y la comparación con el mes anterior ("6 viajes más que en octubre"). "Compartir mi mes" (44 dp) abre el menú de compartir con "Mi noviembre en PiuraGo: 18 viajes y 7 h 50 min en combi. Mi línea: RD-10. Sumé 90 puntos ayudando a otros pasajeros a saber cuándo llega su bus." **El destino favorito no se comparte** (podría decir dónde vive o estudia). Sin viajes: "Este mes todavía no tienes viajes. Usa la guía de viaje y aparecerán aquí." El anónimo recibe la invitación "Crea tu cuenta gratis para ver tu mes en PiuraGo";
  - "Borrar mi historial de viajes" (solo el registrado): pide confirmación ("¿Borrar tu historial de viajes?", con "Cancelar" y "Borrar" en rojo) y avisa "Borramos N viajes de tu historial" o "No pudimos borrar tu historial. Inténtalo de nuevo.";
  - "Qué datos comparto": "Tu ubicación solo se comparte si la activas durante un viaje. Otros pasajeros ven la posición del bus, nunca tu nombre ni tu correo. Puedes dejar de compartir cuando quieras." Al registrado se le agrega: "Con tu cuenta guardamos un resumen de cada viaje: la línea, el horario y la partida y la llegada aproximadas (a unos 100 m), sin el recorrido GPS. Lo usamos para sugerirte cuándo salir y puedes borrarlo cuando quieras."
- En el celular, la hoja del menú se desliza si no entra (letra grande).
- **Comparto mi viaje** (`lib/data/viajes/comparto_mi_viaje.dart` y `lib/features/viaje/comparto_mi_viaje_ui.dart`): durante la guía, arriba de los botones del paso, el botón con borde "Compartir mi viaje" (44 dp). El registrado lo toca, se crea el enlace y se abre el menú de compartir del celular con "Sigue mi viaje a Hospital Sur en PiuraGo: <enlace>". Mientras está activo, el botón se reemplaza por una tarjeta verde "Compartiendo tu viaje · Quien tenga el enlace ve por dónde vas hasta que llegues." con "Dejar de compartir". La app manda la última posición como máximo cada 20 s con la etapa (caminando, esperando o en el bus) y los paraderos que faltan. Deja de compartir sola al llegar o al tocar "Salir del viaje". Si no se pudo crear: "No pudimos crear el enlace. Inténtalo de nuevo." El anónimo recibe la invitación "Crea tu cuenta gratis para que tu familia vea por dónde vas". El contacto abre una página simple del backend (sin app ni cuenta) que dice "Va a Hospital Sur en la A-01", "Va en el bus", "Le faltan 3 paraderos", "Actualizado hace 1 min" y el botón "Ver en el mapa"; al terminar dice "Ya llegó a Hospital Sur". Nunca muestra el nombre ni el correo.
- **Avísame cuando llegue** (`lib/features/viaje/avisame.dart` y `avisame_ui.dart`): en la opción elegida, debajo de "Iniciar viaje", el botón con borde "Avísame cuando llegue" (44 dp). El registrado elige en un diálogo "¿Cuánto tardas en llegar a <paradero>?" (3, 5 o 10 min; 5 por defecto) y toca "Avisarme". Arriba del panel aparece un banner celeste "Te avisamos cuando tu A-01 esté a 5 min de <paradero>" con "Ahora: 9 min" y "Dejar de avisar". La app consulta el ETA hacia ese paradero cada 30 s; cuando falta ese tiempo o menos, avisa una sola vez: vibra, suena, el banner pasa a verde con "Tu A-01 llega en 4 min a <paradero>: sal ya" (o "está llegando", o "llega en unos 5 min … (estimado, sin pasajeros compartiendo)") y, en el navegador con permiso, sale una notificación del sistema aunque la pestaña esté en segundo plano. Después de una hora sin llegar deja de vigilar. En el celular no hay notificación del sistema todavía (no se agregó un paquete nuevo): avisa con la app abierta. El anónimo recibe la invitación "Crea tu cuenta gratis para que te avisemos cuando llegue tu combi". Solo aparece con el backend (en modo demostración no hay ETA).
- **Mi trayecto** (solo con cuenta, `lib/features/viaje/tarjeta_mi_trayecto.dart`): cuando el planificador está vacío y el backend ya aprendió el viaje habitual a esta hora, arriba de Mis lugares aparece una tarjeta celeste "Tu trayecto de siempre" con "Casa → UTP", el consejo ("A esta hora la RD-10 suele ir lenta. Sal a las 7:10 y toma la I-18: llegas 6 min antes.") y el botón "Ir ahora" (44 dp), que llena partida y destino y muestra las líneas. Si no hay trayecto aprendido, sin cuenta o sin red, no ocupa lugar.
- **Historial de viajes** (solo con cuenta, `lib/data/viajes/historial_viajes.dart`): al bajarse de cada bus durante la guía ("Ya bajé"), la app registra un resumen del tramo: la línea, los paraderos de subida y bajada, la partida y la llegada del viaje y los minutos a bordo. Sin cuenta o sin red no pasa nada y la guía sigue igual. Salir del viaje a bordo no registra nada.
- `AuthService` avisa cada cambio de sesión (`ChangeNotifier`) y llega al avatar con `AlcanceCuenta`, así que el avatar se actualiza al entrar o salir.

## Paleta

| Uso | Valor |
|---|---|
| Primario (botones, enlaces, ETA, panel del login, pestaña activa, línea de ruta) | `#3B5BDB` (azul índigo; antes `#342EC1`) |
| Fondo de página y formulario | `#EFF5FD` |
| Superficies (tarjetas, barra lateral, barra superior) | `#FFFFFF` |
| Texto principal | `#121B2D` |
| Texto secundario (código) | `#5D6A78` |
| Borde (código) | `#CEDDEB` |
| Relleno de campos y píldoras | `#EAF0F8` |
| Primario suave (ítem activo, caja del paradero actual, franja de estadísticas, aviso del modal) | `#CEE1FC` |
| Ficha azul de línea y avatar | `#D4E4FD` |
| Caja "Próxima unidad estimada" | `#DDF1FF` |
| Botón secundario | fondo `#EFF5FD`, borde `#CFDBEC` |
| Pista de la barra de progreso | `#CEDBEC` |
| Verde: ícono, barras y punto "demo" / "Estás aquí" | `#009248` / `#00973F` |
| Ficha verde / círculo de viaje finalizado | `#DEF1E4` / `#C5FDD3` |
| Naranja: ícono / ficha | `#D49224` / `#F8ECDC` |
| Rojo: barras y nivel alto / chip "Alta" (fondo) | `#DF342B` / `#FFE4E0` |
| Botón "Finalizar viaje" | `#DD0012` |
| Fondo atenuado detrás de un modal | negro al 80 % aproximadamente |

Mapa ilustrado del prototipo (no aplica al mapa real): base `#D9F8FF`, manzanas `#FCF8DF`, parques `#A0CA9B`, río `#A4E4F2`, avenidas `#FFFFFF`, ruta `#342EC0`.

**Sobre el color primario:** el brief original pedía `#226CCD` y el CSS del repo exportado dice `#005DBD`, pero lo que se ve en el prototipo publicado, y en las capturas del informe APF2, es `#342EC1`. Se propone usar `#342EC1`. El repo exportado no coincide con la vista previa de Lovable.

## Logo oficial (01/12/2026)

- **Login en el celular:** el logo oficial (la combi con la pantalla y el nombre) va en blanco y centrado sobre la cabecera con mapa: `assets/images/logo_piurago.png`, 150 px de ancho y alto fijo según su proporción. El titular "Tu ruta por Piura, más clara y más cerca." va en 14 px, sin negrita (w500) y centrado, con 72 px de aire antes de la hoja blanca; se quitó la bajada, para que el protagonista sea "Inicia sesión".
- **Login en escritorio:** el logo oficial (170 px) en lugar del ícono de bus con "PiuraGo", con el titular de 40 px y la bajada.
- **Barras superiores** (celular y escritorio, en Mapa, línea abierta, Insignias…): el degradado del panel "Hola" de Inicio sin mapa ni ruta (`DegradadoCabecera`), no el índigo plano. En escritorio la barra baja de 77 a 60 px. En el celular lleva el logo oficial (34 px de alto).
- **Barra lateral de escritorio:** el logo oficial centrado, de 56 px de alto.
- **Ícono de la app Android:** la combi del logo, sin el nombre (a 48 px no se lee), sobre el azul del logo `#4B86C0`. La web conserva sus íconos.
- **Crédito de OpenStreetMap:** sin botón ⓘ en las cabeceras ni en el mapa; va en una línea discreta al final del menú de la cuenta ("Mapas © OpenStreetMap contributors"). Decisión de la usuaria para la demo educativa.
- **Fuente del logo:** `logo.jpeg` de 512 × 279 px, que incluye el fondo azul. `logo_piurago.png` (905 × 563) es solo la combi y el nombre, recortados y ampliados; de ahí sale la proporción del alto fijo. Para la Play Store hace falta el logo en alta resolución (idealmente SVG o PNG de 1024 px).

## Inicio (01/12/2026)

- **Saludo:** "Hola, <primer nombre>" con el nombre del registro (el backend lo devuelve en registro y login, y la sesión lo guarda). Si no lo hay, por ejemplo en sesiones antiguas, se deduce del correo.
- **Para tu viaje en bento:** Planificar es el bloque grande en azul noche con el ícono ámbar; Líneas (blanco con borde fino) y Congestión (crema) van apiladas a su lado; Insignias va abajo a lo ancho en celeste. Ningún bloque usa el índigo de "Tu diciembre", para que se lean como bloques distintos. Los bloques crecen con la letra del sistema.

## Líneas y mapa de una línea (01/12/2026)

- **Tarjeta con franja de color:** a la izquierda, una franja a todo el alto con el código y el tipo de servicio en mayúsculas, con los colores de los buses de su empresa (`ColoresDeEmpresa`, en `ruta_card.dart`). Casi todos los buses son blancos con rayas: la franja lleva el primer color de las rayas, con letras blancas, y un filo de 5 px el segundo. El Sol de Piura va en amarillo con letras azules. Las empresas sin colores conocidos (6M Buss) usan el índigo de la app.
- **Fuera de servicio:** Bolognesi 6C (RD-10) y Corredor Morado (RD-19) no se muestran en ninguna parte (Líneas, mapa, planificador), aunque el backend aún las devuelva, ni en los tramos críticos de Congestión. Se reconocen por código o por empresa (`lib/data/lineas_retiradas.dart`). Sus datos se conservan por si vuelven a operar. La app muestra 18 líneas.
- **Recorrido en el mapa:** gris (`trazoRuta` `#636870`) con filo blanco, en lugar del rojo, que era muy invasivo.

## Tarjetas compactas y movimiento (01/12/2026)

- **Tarjeta de línea (Líneas):** una sola fila con un tinte muy ligero del color del bus: insignia con el código en los colores del bus (filo abajo si tiene un segundo color), el nombre y, a la derecha, la frecuencia o la llegada (punto verde si es en vivo) y el pasaje. Sin tipo de servicio, sin lugares (salvo "Pasa por …" al buscar) y sin flecha.
- **Colores de los buses:** lo que dijo Mia manda sobre la tabla que pegó: Nueva Alternativa rosada, Super Star blanco con azul intenso, Sicán rojo con filo amarillo, Guadalupe verde, Urban verde con letras amarillas, EMUTSA rojo y blanco, El Sol de Piura amarillo con letras azules. La tabla completa las demás.
- **Opción de viaje (planificador):** tinte ligero del color del bus y, elegida, el borde de ese color. Sin elegir solo muestra empresa, línea, tiempo, pasaje, el recorrido (con la línea en los colores del bus) y como mucho un aviso; al elegirla se despliegan (animado) dónde subir y bajar, la espera, el tiempo en bus, la frecuencia y los botones.
- **Movimiento** (`lib/core/theme/app_motion.dart`): duraciones de 120, 240 y 320 ms con curvas `easeOutCubic` / `easeInOutCubic`; con "reducir animaciones" del sistema no se anima. Las secciones entran con un fundido y un leve desplazamiento sin perder su estado (`EntradaSuave`); las pantallas que se abren encima usan `TransicionSuave`; las tarjetas de línea, de viaje y los bloques de Inicio se achican un poco al presionarlas (`PresionSuave`); la píldora de la barra lateral cambia de color con transición; en Congestión, al cambiar de franja queda el contenido anterior atenuado con una barra fina en vez del spinner.

## Viaje automático con GPS (01/12/2026)

- **Camina a la parada:** "Ya llegué" se marca solo a 60 m o menos de la parada.
- **Espera el bus:** el pasajero confirma "Ya subí"; también se marca solo si el GPS avanza hacia su bajada, cerca de la línea y a más de 3 m/s (velocidad de vehículo, no caminando).
- **A bordo:** ya no hay "Ya bajé"; el botón es "Ya llegué" y se marca solo a 150 m de la bajada (con el aviso "Bájate aquí").
- **Camina a tu destino:** "Ya llegué" se marca solo a 60 m del destino. Si la bajada ya es el destino, el viaje termina de una vez.
- **Fin:** sale solo el modal "Viaje finalizado · Has llegado a tu destino", con las estadísticas y el botón "Listo", que cierra la guía. Con GPS, bajo "Ya llegué" se lee "Se marca solo cuando llegues".
- **Movimiento:** cada paso entra deslizándose desde la derecha con un fundido, la barra de progreso avanza con transición y el modal entra con un leve rebote.

## Rediseño 2026-11: índigo + ámbar

**Sin ámbar fuera del mapa (30/11/2026):** a pedido del equipo, el amarillo salió de toda la app (el "Go" del logo, la baldosa de Congestión, puntos, insignias, el punto de la sección activa, las barritas de título). El acento pasó al celeste de los íconos del login. El ámbar (`AppColors.ambar`) queda en la ruta, los paraderos y el bus de las cabeceras con mapa (Inicio y Login), en el avatar de la cuenta de la cabecera de Inicio y en las insignias (trofeo, medallas ganadas e ícono de "gana insignias"). El naranja de congestión "media" (`warning`) no cambia: es parte del semáforo verde/naranja/rojo. Las notas de abajo que hablan de ámbar describen el diseño anterior.

**Cambio de tono (30/11/2026):** el primario pasó del morado `#342EC1` (tono 242°, se parecía al morado de las billeteras digitales) a un azul índigo más amigable, `#3B5BDB` (tono 228°). El texto blanco encima sigue en AA (5.7:1). También cambiaron el índigo oscuro (`#221D8F` → `#2B44AE`), la baldosa (`#E4E2FA` → `#E3E9FC`), el degradado de las cabeceras con mapa (`#1B1668` → `#172463`), las sombras índigo y el color de la página pública de viaje compartido del backend. Una prueba (`test/core/paleta_azul_test.dart`) evita que vuelva el morado escrito a mano.

Prototipo aprobado: https://claude.ai/artifact/7X9EMSWAZY7d1oaUDUuMuQ (Inicio, Opciones de viaje, En viaje, Login y hoja de componentes). Reemplaza los tamaños de botones y campos del prototipo de Lovable.

| Uso | Color |
|---|---|
| Acento (`AppColors.accent`): Mi trayecto, puntos, insignias, baldosa de Congestión; desde el 30/11/2026 es el celeste `primarySoft` | `#CEE1FC` |
| Texto e ícono sobre el acento (`onAccent` = `primaryDark`, 6.6:1) | `#2B44AE` |
| Fondo suave / texto del acento (`accentTile` = `indigoTile`, `accentText` = `primaryDark`) | `#E3E9FC` / `#2B44AE` |
| Ámbar (`ambar`): ruta de las cabeceras con mapa, avatar de la cuenta e insignias; texto encima `onAmbar` `#121B2D` | `#F5A524` |
| Baldosa celeste de íconos índigo (`indigoTile`) | `#E3E9FC` |
| Índigo oscuro (`primaryDark`) | `#2B44AE` |
| Tarjeta oscura (Mi trayecto) (`night`) | `#121B2D` |
| Línea secundaria (`teal`) | `#0E7C86` |

- Por qué ámbar: está casi enfrente del índigo en el círculo cromático (complementario dividido). Contrasta en tono y calidez sin pelear con el primario; se usa poco, solo en lo que debe llamar la atención.
- Botones: 52 px de alto, radio 16 px, sombra teñida de índigo (`appFilledButtonStyle`); compacto 40 px, radio 12; ámbar para la acción destacada (`appAccentButtonStyle`). Chips en píldora.
- Campos: 52 px, radio 16 px, sin borde en reposo y borde índigo al enfocar.
- Íconos redondeados (`*_rounded`) dentro de baldosas suaves (`BaldosaIcono`, radio = lado / 3).
- Tarjetas: radio 22–24 px, blancas con sombra suave (`sombraTarjeta`); la opción elegida lleva borde índigo de 2 px.
- Celular: barra inferior flotante (Inicio, Líneas, botón central Mapa, Congestión, Cuenta). La app abre en **Inicio**: saludo, buscador "¿A dónde vas?", Mi trayecto, accesos rápidos, Tu mes e insignias (cada bloque solo con datos reales; sin cuenta, una invitación).
- Escritorio (≥ 760 px): barra lateral azul noche (`night`) con la sección activa en píldora índigo y punto ámbar; barra superior índigo. En el celular la barra de arriba también es índigo.
- Líneas y Congestión abren con el mismo panel de mapa que Inicio y el Login (`BandaEncabezado` usa `FondoCabecera`: mapa teñido, ruta ámbar, velo para el texto y atribución de OpenStreetMap plegable), con antetítulo celeste y título blanco. Como en Inicio, no tienen barra superior (ni "Piura, Perú" en escritorio ni barra con el logo en el celular): la flecha de volver va a la izquierda del título y la cuenta (y el aviso "Modo demostración", si aplica) encima del panel, a la derecha. Solo Mapa conserva la barra superior. Capturas: `capturas/13-lineas-panel-mapa.png` y `capturas/14-congestion-panel-mapa.png`. (Antes: franja índigo lisa con trazos dibujados a mano.)
- Íconos en baldosas solo con la paleta: índigo (`primary` / `indigoTile`), ámbar (`accent` / `accentTile` + `accentText`) y azul noche (`night` con ícono ámbar). `blueTile` es ahora igual a `indigoTile`. El verde queda solo para estados (congestión baja, éxito).
- Accesos del Inicio en baldosas sólidas: Planificar índigo, Líneas índigo oscuro (`primaryDark`), Congestión ámbar e Insignias azul noche.
- Todas las líneas usan el mismo estilo (`indigoTile` + ícono índigo); el tono de la ruta ya no cambia el color.
- Planificar viaje: destino (pin ámbar) y origen (círculo índigo) en una tarjeta blanca unidos por la marca del recorrido; intercambiar en baldosa índigo; indicación en pastilla ámbar; destinos rápidos en pastillas blancas con pin ámbar.
- Los estilos con texto propio (botones, chips) nombran `fuenteApp`; si no, la web los dibuja en Roboto.
- Cabecera de Inicio (saludo y avatar): el fondo es un mapa real de OpenStreetMap teñido de morado (`FondoCabecera`, `lib/features/inicio/cabecera_mapa.dart`), centrado en el usuario si ya dio permiso (nunca lo pide) o en el centro de Piura. Encima va la línea de PiuraTransporta más cercana en ámbar con brillo, hasta 4 paraderos blancos con borde ámbar y un bus ámbar que la recorre despacio; el punto del usuario pulsa. Es decorativo: sin toques y fuera de Semantics. Un degradado morado oscuro (izquierda y abajo) da contraste AA al saludo y a la atribución de OpenStreetMap (obligatoria por la política de teselas): abajo a la derecha se ve "© OpenStreetMap contributors" al abrir y a los 5 s queda solo un botón ⓘ que la vuelve a mostrar (`AtribucionOsm`). En escritorio, Inicio no lleva la barra superior ("Piura, Perú"): el botón de la cuenta va en la cabecera, como en el celular; las demás secciones conservan la barra. El movimiento se apaga con "reducir animaciones" y se pausa con Inicio oculto (TickerMode del shell). Sin teselas (pruebas o sin conexión) queda el morado con la línea dibujada. El fondo baja 56 px por detrás del buscador, como el bloque anterior. Capturas: `capturas/09-inicio-cabecera-mapa.png` y `capturas/10-inicio-escritorio.png`.
- Inicio: títulos de sección con barra ámbar; "Tu mes" en tarjeta índigo degradada con los puntos en ámbar; "Tus insignias" con conteo "N de M ganadas" y cada insignia en su recuadro.
- Avatar con cuenta: ámbar con iniciales oscuras (se ve sobre el índigo).
- Login (celular y escritorio): el bloque morado usa el mismo fondo que la cabecera de Inicio (`FondoCabecera`, ahora compartido en `lib/features/map/cabecera_mapa.dart`): mapa de OpenStreetMap teñido de morado, la línea más cercana al centro de Piura en ámbar con paraderos y bus, y la atribución plegable. Va fijo en Piura (nunca pide la ubicación) y sin gestos. Como el texto ocupa casi todo el bloque, la cámara se corre más al oeste (`corrimientoCamara`: 0.009 en celular, 0.014 en escritorio) y el degradado de la izquierda va encima de la ruta (`veloSobreRuta`): la ruta se ve a la derecha y se apaga detrás del texto, que mantiene el contraste AA. Sin teselas queda el morado con la ruta. En el celular el mapa baja 30 px por detrás de la curva del panel blanco (esquinas de 30 px) del formulario. El logo de PiuraGo y los íconos de los 3 beneficios van en baldosas celestes (`primarySoft`) con el ícono índigo, no en ámbar. En el formulario no hay etiqueta de bienvenida (era ruido visual): el título ("Inicia sesión" o "Crea tu cuenta") y la frase de abajo van centrados; los campos siguen alineados a la izquierda. "Piura" aparece solo en el logo "PiuraGo" y en el titular; el subtítulo dice "Rutas, buses en vivo y congestión, en un solo lugar." y el tercer beneficio "Evita las horas calientes del tránsito.". Capturas: `capturas/11-login-cabecera-mapa.png` y `capturas/12-login-escritorio-mapa.png`.
- Fuente: **Plus Jakarta Sans** (Regular, Medium, SemiBold, Bold y ExtraBold), geométrica y moderna pero con curvas suaves que la hacen cálida. Va dentro de la app en `frontend/assets/fonts/` (licencia SIL OFL en `OFL.txt`) y se aplica desde `AppTheme.light` (`fontFamily`), así que todos los textos la heredan.

## Tipografía y tamaños

- Fuente del prototipo de Lovable: tipo Arial/Helvetica. Desde el rediseño 2026-11 la app usa Plus Jakarta Sans (ver arriba).
- Botones y campos (prototipo de Lovable, ya reemplazado por el rediseño 2026-11): unos 48 px de alto, radio de unos 6 px.
- Formulario del login: 440 px de ancho. Panel izquierdo del login: aprox. 45 % del ancho.
- Barra superior: unos 77 px. Barra lateral: unos 220 px. Panel derecho del mapa: unos 359 px. Modales: unos 440 px de ancho.
- Tarjetas de ruta: 3 columnas en escritorio, 2 hasta 1050 px y 1 hasta 760 px (código).

## Pantallas

### 1. Inicio de sesión (`01-login.png`)
Panel izquierdo de color primario con el logo, el titular "Tu ruta por Piura, más clara y más cerca." y una ilustración de ruta con "Rutas en tiempo real". A la derecha: "BIENVENIDO A PIURAGO", "Inicia sesión", correo, contraseña, botón "Iniciar sesión", "¿No tienes una cuenta? Regístrate aquí" y "Continuar como pasajero anónimo". En móvil el panel pasa a ser una franja superior y se oculta la ilustración (código).
Backend: `POST /api/auth/login`, `POST /api/auth/registro`, `POST /api/usuarios/anonimo`.

### 2. Activa tu ubicación (`02-activa-ubicacion.png`)
Mismo panel izquierdo. A la derecha: círculo con ícono de ubicación, "UN ÚLTIMO PASO", "Activa tu ubicación", "Te mostraremos los paraderos y líneas más cercanas a ti.", botón "Activar ubicación" y "Continuar sin activar ubicación". Es una pantalla completa, no un cuadro flotante.

### 3. Rutas (`03-rutas.png`)
La sección se llama **Líneas** y el título es "Líneas de transporte" (las líneas siguen agrupadas por empresa). Captura: `capturas-app/p8-celular-lineas.png`. Barra superior con "Piura, Perú", la píldora "Modo demostración" (con punto verde) y el avatar. Contenido: "TRANSPORTE URBANO", "Encuentra tu ruta", buscador "Buscar línea, zona o paradero", "Rutas cercanas" con contador de líneas. Tarjeta de línea: ficha de color (azul, verde o naranja), nombre, zona, tres paraderos, "Próxima unidad N min" y botón "Ver en mapa". Si no hay resultados: "No encontramos rutas" / "Prueba con otra línea, zona o paradero."
Backend: `GET /api/rutas`. El buscador filtra en la app. Las líneas reales (RD-05, RD-10...) reemplazan a las inventadas.

**Diseño actual** (rediseñado tomando como referencia la lista de líneas de Moovit y https://piuratransporta.com/rutas). El prototipo usaba tarjetas altas en cuadrícula; con 20 líneas había que bajar mucho para encontrar una.

- **Encabezado:** "TRANSPORTE URBANO" y "Encuentra tu ruta".
- **Acceso a Planificar viaje:** "¿No sabes qué línea tomar?", "Dinos a dónde vas y te decimos qué línea te sirve." y el botón **"Planificar viaje"**, que abre el buscador "¿A dónde vas?" del mapa.
- **Buscador:** "Busca una línea, calle o lugar", con un botón para borrar. Busca por código, nombre, zona, empresa, tipo y lugares por los que pasa.
  - No distingue tildes ni mayúsculas.
  - El código vale con o sin guion ("rd05" = "RD-05").
  - Con varias palabras, deben estar todas.
- **Filtros por tipo:** "Todas", "Urbanas", "Reguladas" e "Interurbanas", cada uno con el número de líneas que coinciden con la búsqueda. Debajo, el total: "N líneas".
- **Una fila compacta por línea**, como en Moovit:
  - el código con el color de su tipo (Regulada azul, Urbana verde, Interurbana naranja);
  - el nombre, y la empresa con el tipo;
  - por dónde pasa: los 3 primeros lugares, o "Pasa por {lugar}" (en color) si la búsqueda coincidió con un lugar;
  - a la derecha, "cada ~N min" (o "Fuera de servicio" en rojo) y el pasaje;
  - tocar la fila abre la línea en el mapa.
- **Orden:** primero las líneas en servicio, en el orden de piuratransporta; al final, las que están fuera de servicio.
- **Sin resultados:** "No encontramos rutas", "Prueba con otra línea, calle o lugar." y el botón "Limpiar búsqueda".

La lógica de filtrado está en `frontend/lib/features/routes/filtro_rutas.dart`.

### 4. Mapa con ruta seleccionada (`04-mapa-ruta-seleccionada.png`)
Buscador "¿A dónde quieres ir?" con botón de ubicación, chip del clima (fuera del alcance: se omite), línea de ruta discontinua con halo blanco, paraderos como círculos blancos con borde primario, tarjeta flotante "Línea 10 · El Moradito, 5 paraderos · ETA 4 min", controles de zoom y ubicación, nota "Recorrido ilustrativo · ETA de demostración". Panel derecho: "RUTA SELECCIONADA", nombre y zona, caja "Próxima unidad estimada", lista "Paraderos de la ruta" con el ETA de cada paradero, botón primario "Estoy a bordo" (inicia el viaje por esa línea). Se quitó "Marcar como superada", que no hacía nada.
Backend: `GET /api/rutas/{id}/paraderos`, `GET /api/reportes-gps/eta/{idRuta}`, `GET /api/rutas/{id}/posiciones`. Mapa real con `flutter_map` + OpenStreetMap.

**Buses en vivo** (`lib/features/map/buses_en_vivo.dart`). Con una línea elegida (en esta pantalla o en Planificar viaje, la del tramo en curso si hay transbordo), la app pide `GET /api/rutas/{id}/posiciones` cada 8 s:
- Cada bus es un círculo con el icono de bus **en el color de la línea**, con borde blanco y debajo su edad: "hace 15 s" (o "hace 2 min"). Al pasar el puntero: "Bus en vivo · hace 15 s".
- Al llegar posiciones nuevas, cada bus **se desliza** (0,8 s) desde su posición anterior más cercana (hasta 300 m); si no hay una cerca, aparece en su lugar.
- Si el dato tiene **menos de 20 s**, un anillo late alrededor del bus (`datoFrescoSegundos`).
- Si yo comparto mi ubicación a bordo, **no se dibuja mi propio bus**: se omite el que está a 25 m o menos de mi GPS (`distanciaBusPropioMetros`); ya me veo como el punto azul.
- Solo hay posiciones anónimas: el modelo `PosicionBus` no tiene ningún identificador de usuario.
- La consulta **se pausa** cuando la app pasa a segundo plano y se detiene al salir de la pantalla. Ante un error se reintenta cada vez más espaciado (16 s, 32 s, hasta 60 s) y el mapa sigue funcionando.
- En el panel, debajo de la próxima unidad (y en Planificar viaje, sobre las opciones y en la guía): **"3 colaboradores en vivo en esta línea"** (icono verde de señal; "1 colaborador…" en singular) o **"Sin colaboradores ahora: tiempo estimado"** (icono de reloj). No se muestra nada hasta la primera respuesta.
- En las tarjetas de Planificar viaje, las líneas con buses reales (según `numeroBuses` o `numeroColaboradores` del ETA) muestran **"En vivo"** con el icono de señal en verde, bajo el pasaje.

> Nota: desde que se unificó el flujo de viaje, "Estoy a bordo" y la guía paso a paso reemplazan al modal de confirmación de abordaje y al panel aparte de viaje en vivo. Las capturas `05-confirmar-abordaje.png` y `06-viaje-en-vivo.png` son previas a ese cambio.

### 5. Elegir el paradero de bajada
Al tocar "Estoy a bordo" aparece un selector "¿Dónde bajás?" con los paraderos de la línea. Al elegir uno arranca la guía de viaje (la misma de Planificar viaje) directamente en el paso "Vas a bordo", con esa línea y ese destino.

### 6. Viaje en vivo = la misma guía paso a paso
Es la guía de Planificar viaje (ver más abajo), no un panel aparte. En el paso "Vas a bordo" hay un interruptor **"Ayudar a otros: compartir mi ubicación (anónima)"**, apagado por defecto (consentimiento explícito). Con el texto de privacidad "Tu ubicación se compartirá de forma anónima con otros usuarios solo mientras dure el viaje." Si se enciende, aparece el indicador "Compartiendo tu ubicación" y, al bajar, un agradecimiento; la elección se recuerda en el almacenamiento local y el interruptor queda siempre visible para apagarlo. Si el backend rechaza 3 reportes seguidos por no creíbles (422: el GPS no coincide con el recorrido de la línea), se deja de compartir y aparece un aviso naranja con ícono de desvío: **"Parece que no vas en esta línea. ¿Cambiaste de línea?"**. Ante un 429 (reportes muy seguidos) la app espera lo que indica el backend, sin mostrar nada.

Con el interruptor encendido, la posición real del GPS se reporta al backend con un throttle (~7 s) y reintento silencioso; nunca se envían las coordenadas de un paradero. Se usa la misma fuente de GPS del mapa (`UbicacionUsuario`), sin una segunda suscripción. El reporte se detiene en "Ya bajé", al salir del viaje, al llegar y al cerrar la pantalla. El avance (paradero actual y siguiente) sale de la posición real, el paradero más cercano de la línea.
Backend: `POST /api/reportes-gps` con `idRuta`, `latitud` y `longitud` cada 5 a 10 segundos (el usuario sale del token). Se detiene al finalizar.

### 7. Viaje finalizado (`07-viaje-finalizado.png`)
Al llegar (paso "Listo") se muestra el resumen: círculo verde con check, "Viaje finalizado", nombre de la línea, franja con Inicio, Duración (real, calculada por la app) y Paraderos, aviso "Ya no estás compartiendo tu ubicación.", botón "Volver al mapa" y enlace "Reportar un problema con este viaje".

### 8. Congestión (`08-congestion.png`)
"ESTADO DEL TRÁNSITO", "Congestión en Piura", pestañas Ahora / Mañana / Tarde / Noche, tarjeta "Nivel general" con chip ("Tránsito lento") y barras por hora (6h a 20h) en verde, primario y rojo; tres tarjetas ("Demora promedio", "Velocidad promedio", "Puntos críticos") y la lista "TRAMOS CRÍTICOS" con nivel ("Alta") y demora, y el botón "Ver mapa".
Backend: `GET /api/historico-congestion/resumen` (y `/exportar` para el Excel).

**Congestión honesta** (`lib/features/congestion/congestion_page.dart`):
- **Encabezado:** "Tránsito en las líneas con datos", con su nivel (color, ícono y texto), "Basado en N líneas y M viajes de los últimos 28 días" y "Actualizado hace N min" cuando el backend sabe la hora del último recálculo. Con menos de 3 líneas con datos (`lineasMinimasParaNivelGeneral`) aparece "Referencial: todavía pocas líneas con datos": una sola línea no describe la ciudad.
- **Barras:** la altura de cada barra es la **velocidad promedio** de la franja, así que más alta significa más rápida. Tienen líneas punteadas de referencia en 10 y 18 km/h (umbrales de nivel) y el valor impreso arriba ("8 km/h"). Debajo va el nivel con ícono y texto (Lento, Moderado, Fluido). Una franja sin datos se dibuja con contorno punteado y "Sin datos". No hay tooltips: cada barra se lee con el lector de pantalla ("Mañana: congestión alta, 8 km/h"), igual que las tarjetas ("Velocidad promedio: 8.2 km/h").
- **Selector:** las franjas van en una sola fila que se desliza de lado, con "Ahora" primero y la franja en curso marcada con "ahora". Cada botón mide al menos 44 dp.
- **Tramos críticos:** además de "Ver mapa" tienen "**Ver alternativas**", que abre Planificar viaje entre el paradero de inicio y el de fin del tramo. El ranking ya considera la congestión, así que aparecen otras líneas.
- **Actualizar:** deslizar hacia abajo vuelve a pedir el resumen.

**Congestión con adelanto** (sin cuenta): se ve todo lo de **ahora**, es decir el nivel, las barras del día, los tramos críticos, "Ver alternativas" y la pestaña de la franja en curso. Las otras franjas llevan un candado (ícono y, para el lector de pantalla, "Tarde 17-20h, requiere cuenta"). Al tocarlas, o al tocar "Exportar a Excel", se abre la **invitación a crear la cuenta** (`lib/features/auth/invitacion_cuenta.dart`): ícono de candado abierto, el beneficio ("Crea tu cuenta gratis para ver cómo estará más tarde" o "…para descargar la congestión en Excel"), "Es gratis y solo necesitas tu correo.", el botón "Crear cuenta gratis" (lleva al registro) y "Ahora no". Es una hoja inferior desplazable, para que entre con letra grande. Al iniciar sesión los candados desaparecen solos, porque la pantalla escucha la sesión.

## Planificar viaje ("¿A dónde vas?")

Modo del panel del mapa que responde qué líneas tomar entre dos puntos. Código en `frontend/lib/features/viaje/`. El flujo toma como referencia el buscador de https://piuratransporta.com/: se pide primero el destino, se elige con un solo clic y la búsqueda corre sola.

### Flujo

1. Se abre al entrar por "Mapa" en la navegación (sin ruta indicada). El mapa se centra en Piura y no dibuja ninguna línea. Desde el panel "Ruta seleccionada" se llega con el botón "Planificar viaje", sin cambiar de pantalla.
2. **Destino primero** ("Escribe tu destino…") y luego el **origen** ("Escribe el punto de partida…"). Cada lugar se elige con un clic:
   - **Una sugerencia**, como en piuratransporta.com. Es una sola lista de hasta 5 lugares:
     - **Primero, al instante y sin red:** los paraderos y la **base propia de Piura**. La base tiene unas 2470 calles, avenidas, jirones, urbanizaciones, mercados, colegios, hospitales y otros lugares de Piura, Castilla y Veintiséis de Octubre, tomados de OpenStreetMap. Está en `lib/data/lugares/lugares_piura.dart`.
     - **Si faltan para llegar a 5:** desde la 2.ª letra, 300 ms después de la última tecla, se completan con el buscador en línea (Photon, sobre OpenStreetMap), **solo dentro de Piura metropolitana**. Mientras tanto se ve "Buscando más lugares…" y, debajo de esos resultados, "Búsqueda de lugares: Photon · © OpenStreetMap contributors".
     - **Cada lugar** muestra su nombre, dónde queda (por ejemplo, "José María Escrivá de Balaguer, Piura") y un ícono de paradero, calle, zona u otro lugar.
     - **Abreviaturas:** "jr", "jirón" y "calle" valen lo mismo. En OpenStreetMap el Jr. Lima del centro se llama "Calle Lima", y lo mismo pasa con Tacna, Libertad o Ayacucho. "av" = avenida, "psje" = pasaje, "urb" = urbanización.
     - **Cómo se elige:** con un clic del mouse, un toque o las flechas ↑/↓ y Enter. Enter sin resaltar elige la primera sugerencia; Escape cierra la lista.
     - **Al elegir:** el mapa marca el punto y lo centra.
   - **Un destino rápido:** botones con los 6 lugares por los que pasan más líneas. Se muestran mientras el campo activo está vacío.
   - **Un punto del mapa** ("Toca el mapa para fijar tu destino." / "… tu origen."). El punto toma el nombre de la calle conocida más cercana, a menos de 250 m: "Cerca de Calle Lima". Si no hay ninguna, se llama "Punto en el mapa". No usa la red.
   - Al elegir el destino, el foco pasa solo al origen. Hay botones para intercambiar origen y destino y para limpiar.
3. Con el origen y el destino definidos, **la búsqueda corre sola**: no hay botón "Buscar ruta".
   - **Barra resumen:** como en Moovit, los campos se resumen en una barra "Desde … / Hasta …" con intercambiar, limpiar y **"Cambiar"** (vuelve a mostrar los campos). Así queda espacio para los resultados.
   - La mejor línea queda elegida y se dibuja en el mapa solo en el tramo del viaje, con una línea índigo delgada (5 px, filo blanco: `RutaMap.lineaDeViaje`, `EstiloTrazo.viaje`). El paradero donde se sube y el de bajada van destacados (círculo índigo con bus); los paraderos intermedios, como puntos blancos chicos con borde índigo. También el origen (verde), el destino (rojo) y las caminatas punteadas en gris. Con transbordo, la segunda línea usa el mismo estilo. En Líneas el recorrido entero sigue rojo y grueso (`EstiloTrazo.linea`).
4. Cada tarjeta, como en Moovit, muestra de arriba abajo:
   - arriba, una insignia redonda (clave `opcion-destacada`): **"Más rápida"** (azul primario, icono de rayo) en la primera opción y **"Menos caminata"** (verde, icono de persona caminando) en la que camina al menos 150 m menos; si la más rápida también es la de menos caminata, **"Más rápida y menos caminata"**. Con una sola opción no hay insignia;
   - la **duración aproximada** del viaje en grande ("≈ 14 min", con "aprox.") y el **pasaje** a la derecha;
   - la **tira del recorrido**: 🚶 minutos a pie › [🚌 código de la línea, con su color] › 🚶 minutos a pie;
   - la línea, la empresa y el tipo de servicio;
   - "Sube en {paradero} · {m} m a pie ({min} min)" y "Baja en {paradero} · {m} m a pie ({min} min)". En Piura la combi para donde se le hace la seña, así que además de los paraderos conocidos hay un punto cada 150 m del recorrido; ese punto se nombra por el lugar conocido más cercano: "Sube en la esquina cerca de Open Plaza";
   - "Pasa cada ~{n} min";
   - si el histórico dice que la línea va lenta en esta franja, el aviso **"Tránsito lento ahora · +4 min"** (icono de semáforo en ámbar y texto oscuro: no depende solo del color);
   - en la primera opción, si gana por el tráfico (sin los datos de congestión habría ganado otra), **"Más rápida por menos tráfico"** (icono de rayo en verde);
   - en la tarjeta elegida, si un tramo del viaje tiene congestión alta: "Más lento: saliendo de {paradero}".

   Un clic en otra tarjeta la elige y cambia el mapa. El mapa dibuja **solo el camino del viaje**: el tramo de cada línea entre el paradero donde se sube y el de bajada (`tramoDelTrazado`, `PlanificadorViaje.recorridoDe`), con sus paraderos intermedios y las caminatas punteadas; no la línea entera. La tarjeta elegida se resalta y muestra el botón **"Iniciar viaje"**.

   **Qué opciones se ofrecen** (en `busqueda_viaje.dart`). Como piuratransporta, una línea **llega** si pasa a 400 m o menos en línea recta del origen y del destino (`caminataMaximaMetros` = 400 m × 1.3 por las calles). Nunca se ofrece una opción en la que se camina tanto o más que yendo a pie todo el camino, ni una línea que da un rodeo enorme (más de 2 veces la línea recta + 1 km: `factorDesvioMaximo`, `desvioExtraMetros`).
   - **Directas:** por cada línea se prueban los 3 paraderos más cercanos al origen y los 3 más cercanos al destino (`paraderosCandidatos`) y se elige el par que da menos caminata más bus. Si la línea tiene trazado oficial, el trazado dice hacia qué terminal va la combi; los trazados oficiales son de un solo sentido, así que un viaje "al revés" es la vuelta y no se descarta.
   - **Con transbordo (máximo uno):** solo si **ninguna** línea va directo (aunque la directa sea más lenta: no se sugiere pagar dos pasajes si una sola combi te lleva), se combinan dos líneas A y B con paraderos a 250 m o menos entre sí (`distanciaTransbordoMetros`), buscados con un índice espacial de celdas. La tarjeta dice "RD-10 › caminar 2 min › RD-12" (icono de transbordo) y la tira del recorrido muestra las dos líneas. El pasaje es la suma de los dos; la espera de la B es la mitad de su frecuencia (o 5 min si no se conoce). Se ofrecen como máximo 3.
   - **Caminata larga:** si no hay nada (ni directa ni con transbordo a 400 m), se busca de nuevo con caminatas de hasta 1200 m (`caminataLargaMaximaMetros`). La tarjeta lo marca con un icono de caminata en ámbar: "La línea RD-10 te deja a 900 m de tu destino (≈ 12 min a pie)" (o "pasa a … m de tu origen"), con los metros redondeados a 50.

   **Cómo se estima la duración** (en `busqueda_viaje.dart`; es aproximada):
   - **Caminatas:** por las calles, la línea recta × 1.3 (`factorCaminata`: Piura es una cuadrícula y la distancia real es 25 a 40 % mayor), a 80 m por minuto. Los 400 m de caminata máxima (520 m por las calles) se comparan con esa distancia.
   - **Espera:** la mitad de la frecuencia de la línea; 0 si no se conoce.
   - **Tramo en bus:** la distancia en línea recta entre los dos paraderos × 1.3 (`factorRecorridoBus`), a la **velocidad de la línea en la franja de ahora** según el histórico de congestión (`GET /api/historico-congestion/velocidades`, pedido **una sola vez** al cargar). Si se midieron tramos dentro del recorrido del pasajero, se usa el promedio armónico de esos tramos. La velocidad se limita entre 5 y 40 km/h (`velocidadBusMinimaKmh`, `velocidadBusMaximaKmh`).
   - **Sin datos de la línea** (o sin backend): 300 m por minuto, unos 18 km/h (`velocidadBusMetrosPorMinuto`), y el dato dice "En bus ~9 min (estimado)".
   - **Orden:** `compararOpciones` usa estos tiempos, así que una línea con tráfico lento puede bajar aunque pase más seguido.
5. **Iniciar viaje** abre una guía de 4 pasos que el pasajero avanza a mano, con una **barra de progreso** de 4 tramos:

   | Paso | Texto | Botón |
   |---|---|---|
   | 1 | "Camina a la parada" | "Ya llegué" |
   | 2 | "Espera el bus {código}" | "Ya subí" |
   | 3 | "Vas a bordo" y "Bájate cerca de {paradero}" + interruptor opt-in "Ayudar a otros: compartir mi ubicación (anónima)" | "Ya bajé" |
   | 4 | "Camina a tu destino" | "Ya llegué" |
   | Final | "Llegaste" | "Listo" |

   **Con transbordo** la guía tiene 7 pasos (la barra, 7 tramos): 1 "Camina a la parada", 2 "Espera el bus {A}", 3 a bordo de la A ("Bájate cerca de {X}"), 4 **"Camina a {Y}"** con "Baja en {X} y camina {m} m ({min} min)" (icono de transbordo, botón "Ya llegué"), 5 **"Sube a la línea {B}"** con el paradero y la frecuencia ("Ya subí"), 6 a bordo de la B, 7 "Camina a tu destino". El GPS colaborativo reporta con la línea del tramo en curso: al subir a la B, el reporte pasa a la B. En el mapa se ven las dos líneas, los cuatro paraderos y las tres caminatas punteadas.

   En todo momento está "Salir del viaje". El GPS se comparte **solo** si el pasajero enciende el interruptor del paso 3 (opt-in, apagado por defecto); mientras esté apagado, la guía no usa el GPS ni envía nada. Es el mismo flujo al que se entra por Líneas > Ver en mapa con "Estoy a bordo".
6. **Disposición:**
   - **Escritorio** (700 px o más): el mapa y, a la derecha, el panel de 359 px.
   - **Celular:** como en Moovit y piuratransporta, el mapa ocupa toda la pantalla y el panel es una **hoja que se desliza desde abajo**. Empieza a media pantalla y se puede bajar (para ver el mapa) o subir (para ver todos los resultados).
7. El mapa se reencuadra cada vez que cambian el origen, el destino o la línea elegida:
   - con dos o más puntos distintos, se encuadran todos con margen;
   - con un solo punto, o varios casi iguales (a menos de 30 m), se centra con zoom 15.

Mensajes:

| Caso | Mensaje |
|---|---|
| Ninguna línea sirve, ni con transbordo ni caminando hasta 1200 m | "No encontramos una ruta" y "Ninguna línea pasa cerca, ni con un transbordo. Mueve el pin a una avenida cercana o prueba otro destino." |
| Origen y destino a menos de 300 m | "Todo el trayecto es caminando ({m} m)." |
| Falla la carga de las rutas | "No pudimos cargar las rutas." con el botón "Reintentar" |

### Reglas de búsqueda

- **Lugares locales:** primero los paraderos que entrega `RutasRepository`, con nombres únicos sin distinguir mayúsculas ni tildes. Si un nombre se repite, se usa la coordenada del primero.
- **Base propia de Piura:** va después de los paraderos, sin repetir un nombre que ya es paradero. Las calles más importantes van primero.
- **Orden de las sugerencias:** primero los nombres que empiezan con lo escrito, luego los que tienen cada palabra escrita y al final los que la contienen.
- **Buscador en línea:** solo se consulta si los lugares locales no llenan las 5 sugerencias. Es `BuscadorLugares`; ver `docs/diseno/mapa-osm.md`.
  - No repite un nombre que ya está entre los locales.
  - Si el texto empieza con un tipo de vía ("jr lima", "Av. Grau"), busca solo el nombre entre las calles de Piura.
- **Respuestas guardadas:** cada respuesta se guarda por texto, así que volver a escribir lo mismo no hace otra petición.
- **Respuestas tardías:** si llega la respuesta de un texto anterior, se ignora.
- **Si el buscador falla** (sin red, 429 o 5xx), quedan los paraderos y la nota "No pudimos buscar más lugares. Revisa tu conexión."
- **Reintentos:** nunca reintenta solo. Tras un 429 no pide nada durante 5 segundos.
- **Privacidad:** solo se envía el texto escrito, un punto fijo de Piura (-5.1945, -80.6328) y el recuadro de Piura metropolitana. Nunca la ubicación real del usuario.
- **Carga:** los paraderos de todas las rutas se piden en paralelo una sola vez y quedan en memoria.
- **Distancia:** en línea recta, con la fórmula de Haversine.
- **Paraderos de cada ruta:** en cada ruta activa con al menos 2 paraderos se toma el paradero más cercano al origen (sube) y el más cercano al destino (baja).
- **Rutas que sirven:** la ruta sirve si las dos caminatas miden 600 m o menos (`caminataMaximaMetros`) y si sube y baja en paraderos distintos.
- **Tiempo a pie:** 80 m por minuto (`velocidadCaminataMetrosPorMinuto`), redondeado hacia arriba.
- **Sentido:** no se filtra por orden ni por sentido, porque las líneas son de ida y vuelta y el orden de los paraderos es aproximado. Tampoco se muestran las paradas intermedias.
- **Orden de los resultados:** primero por caminata total; a igual caminata, por frecuencia (la menor primero), luego por pasaje (el menor primero) y al final por nombre. Si falta la frecuencia o el pasaje, la ruta va al final.
- **Rutas fuera de servicio:** no se incluyen en los resultados ni en los lugares frecuentes.
- **Destinos rápidos:** los 6 lugares por los que pasan más líneas activas.
- **Mis lugares** (`lib/features/viaje/mis_lugares_ui.dart`): fichas con ícono (casa, birrete, maletín, bus o estrella) y el nombre, **arriba** de "Destinos rápidos", con Casa, Estudio y Trabajo primero. Un toque lleva al lugar; mantener presionado ofrece 'Borrar "Casa"'. Cada ficha mide al menos 44 dp. Para guardar: con el viaje buscado, la estrella de la barra "Desde → Hasta" ("Guardar en Mis lugares") abre un diálogo con Casa / Estudio / Trabajo / Otro (y Paradero si el destino es un paradero). Con "Otro" se propone el nombre del lugar (hasta 40 caracteres). Sin cuenta se guarda en el dispositivo y el aviso "Guardado en este dispositivo" ofrece "Crear cuenta", que abre la invitación "Crea tu cuenta gratis para tener tus lugares en el celular y en la web". Con cuenta: "Guardado en tu cuenta". Al iniciar sesión, los lugares del dispositivo se suben a la cuenta.

### Límites

- **No sigue el recorrido real.** La búsqueda es por cercanía a los paraderos, que hoy son **propuestos** (ver `docs/datos/paraderos-propuestos.md`). Una línea puede salir como resultado aunque su recorrido real no pase por ese tramo.
- **OpenStreetMap en Piura está menos completo que Google.** Faltan negocios y números de puerta, y algunos sitios tienen otro nombre (por ejemplo, "utp" no encuentra la sede de Piura).
- **Un punto por calle.** En la base propia y en Photon cada calle tiene un solo punto, cerca de su centro. Si una calle con el mismo nombre está en zonas separadas, aparece una vez por zona. En una avenida larga, las líneas se buscan alrededor de ese punto, no a lo largo de toda la avenida.
- **Solo Piura metropolitana.** No se sugieren lugares fuera de Piura, Castilla, Veintiséis de Octubre y Catacaos: las líneas no llegan ahí.
- **La base propia es una foto de OpenStreetMap.** Corresponde al 24/10/2026. Para actualizarla se vuelve a correr `frontend/tool/generar_lugares_piura.py`.
- **Servicio de uso justo.** El servicio público de Photon no garantiza disponibilidad. Si falla, la base propia sigue funcionando. Para producción conviene un servidor propio o pasar por el backend.
- **Caminata en línea recta.** No sigue las calles, así que la caminata real es más larga.
- **Una sola línea.** No combina dos líneas (transbordos).
- **Sin "Mi ubicación".** Requiere geolocalización y queda para otra tarea: el origen se elige como el destino.
- **La guía de viaje es manual.** El pasajero avanza los pasos a mano; no sigue al bus ni calcula el ETA. El GPS colaborativo está integrado como opt-in en el paso "Vas a bordo" (ya no es un flujo aparte).
- **Puntos del mapa sin nombre.** Se llaman "Punto en el mapa", porque no se hace geocodificación inversa.

## Diferencias entre el prototipo y el backend (decisiones pendientes)

| Tema | Detalle |
|---|---|
| ETA por paradero | El prototipo muestra los minutos de cada paradero y el RF-05 pide el ETA hacia un paradero; el endpoint solo recibe `idRuta` y devuelve un único ETA |
| Paraderos con coordenadas | Se cargan al final del proyecto: hasta entonces el mapa real no puede dibujar rutas ni ubicar el paradero actual |
| Congestión | Pestañas del prototipo vs franjas del backend (`MANANA_PICO`, `MEDIO_DIA`, `TARDE_PICO`, `NOCHE`); barras por hora vs una por franja; "+18 min" vs `demora_promedio` en minutos por kilómetro; tramos con nombre vs solo `cantidad_puntos_criticos`; "nivel general" de la ciudad vs cálculo por ruta |
| Recálculo de la congestión | Hoy es manual (`POST /api/historico-congestion/recalcular`, solo usuarios registrados) |
| Semáforo | El informe pide verde, amarillo y rojo; el prototipo usa el color primario para el nivel medio |
| Acceso con Google y correo institucional | No están en el RF-01 (solo correo y contraseña): se quitaron los botones, que solo decían "próxima versión" |
| Alertas de tráfico y ruta alternativa | No están en los requerimientos ni en el backend |
| Reportar un problema con el viaje | No está en los requerimientos ni en el backend |
| "Estoy a bordo" (antes "Compartir ruta") | Se renombró: "Compartir ruta" sonaba a enviar un enlace. Ahora inicia la guía de viaje por esa línea; compartir el GPS es un opt-in dentro de la guía |
| Clima y "Marcar como superada" | Fuera del alcance: se omiten (el botón se quitó) |
| GPS en web | En el navegador el GPS funciona normalmente solo con la pestaña abierta: la colaboración confiable es en la app móvil |

Varias de estas diferencias ya están como Issues en GitHub (hitos "APF3 (semana 12)" y "Proyecto final (semana 18)").

## Estrategia para construir

- Un repositorio de datos de prueba intercambiable con el real (misma interfaz), para construir pantallas sin esperar paraderos reales. Mientras use datos de prueba, mostrar la píldora "Modo demostración".
- Orden sugerido: tema (Issue #5), sesión anónima y cliente HTTP (Issue #6), lista de rutas con datos reales del backend, detalle y mapa, viaje en vivo, congestión.
- Backend local: `http://localhost:8080`. En el emulador de Android: `http://10.0.2.2:8080`.

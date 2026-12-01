# Manual de usuario de PiuraGo

PiuraGo te ayuda a moverte en combi por Piura: muestra las rutas y sus paraderos, te dice cuánto falta para que pase la próxima unidad, te arma el viaje (con transbordos si hace falta) y te muestra en qué horas hay más tráfico. Los tiempos en vivo salen del GPS de los propios pasajeros que **eligen** compartir su ubicación durante el viaje.

- **Web:** https://piuragoo.netlify.app
- **Android:** instala el APK que comparte el equipo (permite instalar apps de origen desconocido solo para este archivo).

## 1. Entrar

En la pantalla **"BIENVENIDO A PIURAGO"** tienes dos opciones:
- **Iniciar sesión** con tu correo y contraseña, o registrarte con tu nombre, correo y una contraseña de 8 caracteres o más.
- **"Continuar como pasajero anónimo"**: entras sin cuenta. La app crea un identificador aleatorio para tu equipo y no te pide datos personales.

Si te equivocas de contraseña muchas veces seguidas, por seguridad tendrás que esperar unos minutos antes de volver a intentarlo.

## 2. Tu ubicación (opcional)

La app puede pedirte **"Activar ubicación"** para mostrarte los paraderos y las líneas cercanas.
- **Si aceptas**, el mapa te ubica y el planificador usa tu posición como punto de partida.
- **Si no aceptas**, puedes usar todo igual: busca las rutas a mano, mueve el mapa y elige el origen escribiéndolo.

Dar permiso de ubicación **no** significa compartirla con otros. Compartir es una decisión aparte (punto 5).

## 3. Consultar rutas

En **"TRANSPORTE URBANO"** ves todas las líneas, con su empresa, horario, pasaje y cuánto falta para la próxima unidad.
- Usa el buscador para filtrar por línea, zona, paradero o empresa.
- Toca **"Ver mapa"** para abrir la ruta.

En **"RUTA SELECCIONADA"** verás:
- el recorrido y los paraderos en orden;
- el tiempo de la próxima unidad:
  - **"En vivo: N pasajeros comparten el GPS"** si hay colaboradores; el tiempo sale de su posición real y en el mapa aparecen las combis;
  - **"Sin colaboradores ahora: tiempo estimado"** si no hay nadie compartiendo; el tiempo se calcula con la frecuencia de la línea y **no** se muestran combis inventadas;
- el botón **"Reportar un cambio"**, para avisar si una ruta o un paradero cambió (por ejemplo, por el cierre de una avenida).

## 4. Planificar un viaje

En **"PLANIFICAR VIAJE"** escribe a dónde vas (y, si quieres, desde dónde). La app propone las mejores opciones: qué línea tomar, en qué paradero subir y bajar, cuánto caminar y, si no hay una línea directa, un **transbordo**. El tiempo considera el tráfico habitual a esa hora.

Toca **"Iniciar viaje"** para que la guía te acompañe: caminar al paradero, esperar la unidad, ir a bordo y bajar.

## 5. Ir a bordo y ayudar a otros (compartir ubicación)

Cuando subas a la combi, toca **"Estoy a bordo"**. La guía pasa a **"Vas a bordo"** y te avisa cuando se acerque tu paradero de bajada.

Si quieres ayudar a otros pasajeros, activa **"Ayudar a otros: compartir mi ubicación (anónima)"**:
- Viene **apagado**: solo se activa si tú lo enciendes.
- Si es la primera vez, el sistema te pedirá el permiso de ubicación. Si lo niegas, no se envía nada.
- Mientras está activo verás **"Compartiendo tu ubicación"**. Tu posición se envía cada pocos segundos **sin tu nombre ni tu correo**: los demás solo ven una combi en el mapa.
- Puedes apagarlo cuando quieras.

Al bajar, toca **"Ya bajé"**. El envío se detiene de inmediato y verás **"Llegaste"** con un agradecimiento. Si sales del viaje con **"Salir del viaje"**, también se detiene.

> Para que el envío funcione, mantén la app abierta durante el viaje.

## 6. Congestión

En **"Congestión en Piura"** ves en qué franjas horarias y tramos hay más tráfico, con colores tipo semáforo, calculado con los viajes que comparten los pasajeros de las últimas cuatro semanas. Con **"Exportar a Excel"** descargas el reporte.

## 7. Preguntas frecuentes

- **¿Alguien puede saber que yo compartí mi ubicación?** No. Los demás solo ven posiciones anónimas recientes, y el sistema borra las ubicaciones exactas a los 30 días.
- **¿Por qué dice "tiempo estimado"?** Porque en ese momento nadie está compartiendo el GPS en esa línea. El tiempo es aproximado, según la frecuencia de la línea.
- **La app no me ubica.** Revisa que el GPS esté encendido y que hayas dado permiso. En el navegador, se activa desde el candado de la barra de direcciones.
- **Veo "No pudimos cargar..."** Revisa tu conexión y toca "Reintentar". Si el servidor estaba inactivo, puede tardar hasta un minuto en responder.

# PiuraGo - Frontend

Aplicación Flutter (móvil y web) de PiuraGo. Mapas con flutter_map + OpenStreetMap.

## Requisitos

- Flutter SDK, canal stable. Verifica con `flutter doctor`.
- Chrome, para probar la versión web.

## Ejecutar

    cd frontend
    flutter pub get
    flutter run -d chrome

### Opciones

- `--dart-define=API_URL=https://...`: dirección del backend (por defecto,
  `http://localhost:8080`; en el emulador de Android, `http://10.0.2.2:8080`).
  Nunca se escribe en el código.
- `--dart-define=DATOS_PRUEBA=true`: la app no usa la red (rutas y lugares de
  prueba, sin sesión con el backend).
- `--dart-define=GEOCODER_URL=https://...`: otro servidor compatible con Photon
  (por defecto, `https://photon.komoot.io/api/`).

    flutter run -d chrome --dart-define=DATOS_PRUEBA=true

### Carga en la web

`web/flutter_bootstrap.js` carga CanvasKit (el motor gráfico, unos 5 MB) desde
los archivos de la propia app y no desde el CDN de Google: con una conexión
lenta, la descarga del CDN dejaba la página en blanco unos 30 segundos. Para
que las fuentes de respaldo tampoco se descarguen de Google, agregar
`--no-web-resources-cdn` a `flutter run` o `flutter build web`.

Sin servidor, la app pide el token anónimo una sola vez y espera 30 segundos
antes de volver a intentarlo (`AuthService.esperaTrasFallo`).

## Sesión con el backend

- **Acceso:** "Iniciar sesión" y "Crea tu cuenta" llaman a `POST /api/auth/login` y
  `POST /api/auth/registro`. "Continuar como pasajero anónimo" pide un token con
  `POST /api/usuarios/anonimo`; si el servidor no responde, la app entra igual con
  datos de demostración.
- **Sesión guardada:** el token, el correo y el identificador del dispositivo se
  guardan cifrados con `flutter_secure_storage` (`lib/data/api/almacen_sesion.dart`).
  Al volver a abrir la app, con una sesión registrada entra directo a Rutas, y el
  pasajero anónimo reutiliza su usuario en lugar de crear uno nuevo.
- **Próxima unidad:** el panel de la ruta muestra el ETA de
  `GET /api/reportes-gps/eta/{idRuta}`. Cuando el backend responde `origen: SIMULADO`
  (nadie comparte el GPS en esa línea), se indica "Tiempo estimado".
- **Congestión:** la pantalla de Congestión muestra
  `GET /api/historico-congestion/resumen`: el nivel de la ciudad, la velocidad y la
  demora promedio, una barra por franja del día y los tramos más lentos entre
  paraderos. "Ahora" deja que el backend elija la franja con su hora; las otras
  pestañas piden `MANANA_PICO`, `MEDIO_DIA`, `TARDE_PICO` o `NOCHE`. Sin viajes
  compartidos en la franja, la pantalla lo explica en vez de mostrar cifras; con los
  datos de prueba avisa que hace falta el servidor.
- **Exportar a Excel:** el botón de Congestión descarga el Excel que arma el backend
  con Apache POI (`GET /api/historico-congestion/exportar`). En el navegador se
  descarga directo; en el celular se abre el menú de compartir (`share_plus`) para
  guardarlo o enviarlo. Ver `lib/core/guardar_archivo.dart`. La prueba de la descarga
  en el navegador corre aparte: `flutter test --platform chrome test/core`.
- **Ids del backend:** las rutas del backend tienen otros ids que los datos locales.
  El trazado oficial y los paraderos de respaldo se buscan por el código de la
  línea (`lib/data/api/http_rutas_repository.dart`).

## Análisis y pruebas

    flutter analyze
    flutter test

## Estructura

    lib/
      main.dart            punto de entrada
      app.dart             MaterialApp y pantallas
      core/                rutas, tema (colores, textos, estilos) y avisos
      data/                modelos (Ruta, Paradero, Lugar) y repositorio de
                           rutas (hoy con datos de prueba)
        lugares/           base propia de Piura (lugares_piura.dart), índice
                           de búsqueda y BuscadorLugares: Photon (en línea)
                           y uno de prueba sin red
      features/
        auth/              inicio de sesión
        location/          activar ubicación
        map/               mapa (OpenStreetMap) y panel de la ruta seleccionada
        routes/            lista de rutas
        shell/             barra lateral y barra superior
        viaje/             Planificar viaje ("¿A dónde vas?"):
          busqueda_viaje.dart      lógica pura (distancias, catálogo, búsqueda)
          planificador_viaje.dart  estado (ChangeNotifier)
          planificar_panel.dart    panel: campos, sugerencias, resultados y guía
          sugerencias_lugares.dart sugerencias mientras se escribe (espera,
                                   caché, fallos y flechas)
          opcion_viaje_card.dart   tarjeta de un resultado
          mapa_viaje.dart          mapa con origen, destino y caminatas
    tool/                  scripts de datos (OpenStreetMap):
                           generar_lugares_piura.py: base propia de lugares;
                           trazados_oficiales.py: trazado y paraderos de las
                           rutas con recorrido oficial de la Municipalidad
    test/                  pruebas de pantallas, del modelo y de la búsqueda
      viaje/               lógica y estado de Planificar viaje, con un
                           repositorio de prueba propio (no usa los datos reales)

El mapa abre en el modo Planificar viaje si se entra desde la barra lateral, y
en el modo Ruta seleccionada si se llega desde "Ver en mapa". Las reglas de la
búsqueda están en `docs/diseno/guia-visual.md`, sección "Planificar viaje".

Mientras no haya paraderos reales, la app usa `FakeRutasRepository` y muestra la
píldora "Modo demostración". La versión que llama al backend se agrega con la
misma interfaz (`RutasRepository`).

## Referencia de diseño

Ver `docs/diseno/guia-visual.md` y las capturas de `docs/diseno/capturas/`. El
prototipo de Lovable es solo referencia visual: no se reutiliza su código.

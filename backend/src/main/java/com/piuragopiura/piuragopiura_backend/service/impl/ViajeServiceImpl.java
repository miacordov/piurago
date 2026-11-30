package com.piuragopiura.piuragopiura_backend.service.impl;

import com.piuragopiura.piuragopiura_backend.dto.AporteDTO;
import com.piuragopiura.piuragopiura_backend.dto.MiMesDTO;
import com.piuragopiura.piuragopiura_backend.dto.ViajeRequestDTO;
import com.piuragopiura.piuragopiura_backend.exception.RecursoNoEncontradoException;
import com.piuragopiura.piuragopiura_backend.exception.SoloRegistradosException;
import com.piuragopiura.piuragopiura_backend.model.Paradero;
import com.piuragopiura.piuragopiura_backend.model.Ruta;
import com.piuragopiura.piuragopiura_backend.model.Usuario;
import com.piuragopiura.piuragopiura_backend.model.UsuarioRegistrado;
import com.piuragopiura.piuragopiura_backend.model.Viaje;
import com.piuragopiura.piuragopiura_backend.repository.ParaderoRepository;
import com.piuragopiura.piuragopiura_backend.repository.ReporteGpsRepository;
import com.piuragopiura.piuragopiura_backend.repository.RutaRepository;
import com.piuragopiura.piuragopiura_backend.repository.UsuarioRepository;
import com.piuragopiura.piuragopiura_backend.repository.ViajeRepository;
import com.piuragopiura.piuragopiura_backend.service.ViajeService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.time.Duration;
import java.time.YearMonth;
import java.time.format.DateTimeParseException;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import java.time.Clock;
import java.time.ZoneId;

@Service
public class ViajeServiceImpl implements ViajeService {

    static final int MAX_MINUTOS = 240;
    static final int MAX_VIAJES_POR_DIA = 30;
    static final int MAX_NOMBRE = 80;
    static final int REPORTES_PARA_COMPARTIDO = 3;
    static final int PUNTOS_POR_VIAJE_COMPARTIDO = 10;
    static final int META_GUIA = 10;
    static final int META_MADRUGADOR = 5;
    static final int META_CONSTANTE = 7;
    static final int META_EXPLORADOR = 5;
    static final LocalTime HORA_MADRUGADOR = LocalTime.of(7, 0);
    /** 3 decimales de grado son unos 110 m. */
    static final int DECIMALES = 3;

    private final ViajeRepository viajeRepository;
    private final UsuarioRepository usuarioRepository;
    private final RutaRepository rutaRepository;
    private final ParaderoRepository paraderoRepository;
    private final ReporteGpsRepository reporteGpsRepository;
    private final Clock reloj;

    @Autowired
    public ViajeServiceImpl(ViajeRepository viajeRepository, UsuarioRepository usuarioRepository,
                            RutaRepository rutaRepository, ParaderoRepository paraderoRepository,
                            ReporteGpsRepository reporteGpsRepository) {
        this(viajeRepository, usuarioRepository, rutaRepository, paraderoRepository, reporteGpsRepository,
                Clock.system(ZoneId.of("America/Lima")));
    }

    /** Para los tests: el reloj fija el fin del viaje. */
    ViajeServiceImpl(ViajeRepository viajeRepository, UsuarioRepository usuarioRepository,
                     RutaRepository rutaRepository, ParaderoRepository paraderoRepository,
                     ReporteGpsRepository reporteGpsRepository, Clock reloj) {
        this.viajeRepository = viajeRepository;
        this.usuarioRepository = usuarioRepository;
        this.rutaRepository = rutaRepository;
        this.paraderoRepository = paraderoRepository;
        this.reporteGpsRepository = reporteGpsRepository;
        this.reloj = reloj;
    }

    @Override
    @Transactional
    public Viaje registrar(Long idUsuario, ViajeRequestDTO pedido) {
        Integer minutos = pedido.minutos();
        if (minutos == null || minutos < 1 || minutos > MAX_MINUTOS) {
            throw new IllegalArgumentException(
                    "La duración del viaje debe estar entre 1 y " + MAX_MINUTOS + " minutos");
        }
        Usuario usuario = usuarioRepository.findById(idUsuario)
                .orElseThrow(() -> new RecursoNoEncontradoException("Usuario no encontrado: " + idUsuario));
        if (!(usuario instanceof UsuarioRegistrado)) {
            throw new SoloRegistradosException("Crea tu cuenta gratis para guardar tus viajes");
        }
        Ruta ruta = rutaRepository.findById(pedido.idRuta())
                .orElseThrow(() -> new RecursoNoEncontradoException("Ruta no encontrada: " + pedido.idRuta()));

        LocalDateTime fin = LocalDateTime.now(reloj);
        if (viajeRepository.countByUsuarioIdUsuarioAndInicioGreaterThanEqual(
                idUsuario, fin.toLocalDate().atStartOfDay()) >= MAX_VIAJES_POR_DIA) {
            throw new IllegalArgumentException("Ya registraste " + MAX_VIAJES_POR_DIA + " viajes hoy");
        }

        Viaje viaje = new Viaje();
        viaje.setUsuario(usuario);
        viaje.setRuta(ruta);
        viaje.setParaderoSubida(paraderoDe(ruta, pedido.idParaderoSubida()));
        viaje.setParaderoBajada(paraderoDe(ruta, pedido.idParaderoBajada()));
        Lugar partida = lugar("La partida", pedido.partidaNombre(), pedido.partidaLatitud(), pedido.partidaLongitud());
        Lugar llegada = lugar("La llegada", pedido.llegadaNombre(), pedido.llegadaLatitud(), pedido.llegadaLongitud());
        viaje.setPartidaNombre(partida.nombre());
        viaje.setPartidaLatitud(partida.latitud());
        viaje.setPartidaLongitud(partida.longitud());
        viaje.setLlegadaNombre(llegada.nombre());
        viaje.setLlegadaLatitud(llegada.latitud());
        viaje.setLlegadaLongitud(llegada.longitud());
        viaje.setFin(fin);
        viaje.setInicio(fin.minusMinutes(minutos));
        viaje.setReportesGps((int) reporteGpsRepository.countByUsuario_IdUsuarioAndRuta_IdRutaAndFechaHoraBetween(
                idUsuario, ruta.getIdRuta(), viaje.getInicio(), fin));
        return viajeRepository.save(viaje);
    }

    private Paradero paraderoDe(Ruta ruta, Long idParadero) {
        if (idParadero == null) return null;
        Paradero paradero = paraderoRepository.findById(idParadero)
                .orElseThrow(() -> new RecursoNoEncontradoException("Paradero no encontrado: " + idParadero));
        if (paradero.getRuta() == null || !ruta.getIdRuta().equals(paradero.getRuta().getIdRuta())) {
            throw new IllegalArgumentException(
                    "El paradero " + idParadero + " no es de la línea " + ruta.getIdRuta());
        }
        return paradero;
    }

    private record Lugar(String nombre, BigDecimal latitud, BigDecimal longitud) { }

    /**
     * Partida o llegada: opcional, pero con latitud y longitud juntas y dentro de
     * Perú. Se redondea a 3 decimales (unos 100 m): alcanza para reconocer el
     * viaje de siempre y calcular la caminata sin guardar la puerta exacta.
     */
    private static Lugar lugar(String cual, String nombre, BigDecimal latitud, BigDecimal longitud) {
        if ((latitud == null) != (longitud == null)) {
            throw new IllegalArgumentException(cual + " necesita latitud y longitud");
        }
        String texto = nombre == null || nombre.isBlank() ? null : nombre.strip();
        if (texto != null && texto.length() > MAX_NOMBRE) texto = texto.substring(0, MAX_NOMBRE);
        if (latitud == null) return new Lugar(texto, null, null);
        CoordenadasPeru.validar(latitud, longitud);
        return new Lugar(texto, latitud.setScale(DECIMALES, RoundingMode.HALF_UP),
                longitud.setScale(DECIMALES, RoundingMode.HALF_UP));
    }

    @Override
    @Transactional(readOnly = true)
    public AporteDTO aporte(Long idUsuario) {
        List<Viaje> viajes = viajeRepository.findByUsuarioIdUsuarioOrderByInicioAsc(idUsuario);
        List<Viaje> compartidos = viajes.stream().filter(ViajeServiceImpl::compartio).toList();

        // Guía: la línea donde más compartió (a igual cantidad, la primera).
        Map<Long, Long> porLinea = new LinkedHashMap<>();
        Map<Long, String> codigos = new HashMap<>();
        for (Viaje v : compartidos) {
            if (v.getRuta() == null) continue;
            porLinea.merge(v.getRuta().getIdRuta(), 1L, Long::sum);
            codigos.putIfAbsent(v.getRuta().getIdRuta(), v.getRuta().getCodigo());
        }
        Long mejorLinea = porLinea.entrySet().stream()
                .max(Map.Entry.<Long, Long>comparingByValue())
                .map(Map.Entry::getKey)
                .orElse(null);
        int enMejorLinea = mejorLinea == null ? 0 : porLinea.get(mejorLinea).intValue();
        String nombreGuia = mejorLinea == null || codigos.get(mejorLinea) == null
                ? "Guía de tu línea" : "Guía de la " + codigos.get(mejorLinea);

        int madrugadas = (int) compartidos.stream()
                .filter(v -> v.getInicio().toLocalTime().isBefore(HORA_MADRUGADOR)).count();
        int dias = (int) compartidos.stream().map(v -> v.getInicio().toLocalDate()).distinct().count();
        int lineas = (int) viajes.stream().filter(v -> v.getRuta() != null)
                .map(v -> v.getRuta().getIdRuta()).distinct().count();

        List<AporteDTO.Insignia> insignias = List.of(
                insignia("PRIMER_APORTE", "Primer aporte",
                        "Comparte tu ubicación en un viaje", compartidos.size(), 1),
                insignia("GUIA_DE_LINEA", nombreGuia,
                        "Comparte 10 viajes en una misma línea", enMejorLinea, META_GUIA),
                insignia("MADRUGADOR", "Madrugador",
                        "Comparte 5 viajes que empiecen antes de las 7:00", madrugadas, META_MADRUGADOR),
                insignia("CONSTANTE", "Constante",
                        "Comparte tus viajes en 7 días distintos", dias, META_CONSTANTE),
                insignia("EXPLORADOR", "Explorador",
                        "Viaja en 5 líneas distintas", lineas, META_EXPLORADOR));
        return new AporteDTO(compartidos.size() * PUNTOS_POR_VIAJE_COMPARTIDO, viajes.size(),
                compartidos.size(), insignias);
    }

    /** Compartió su ubicación en el viaje: al menos {@link #REPORTES_PARA_COMPARTIDO} reportes. */
    private static boolean compartio(Viaje v) {
        return v.getReportesGps() != null && v.getReportesGps() >= REPORTES_PARA_COMPARTIDO;
    }

    private static AporteDTO.Insignia insignia(String codigo, String nombre, String descripcion,
                                               int avance, int meta) {
        return new AporteDTO.Insignia(codigo, nombre, descripcion, avance >= meta, Math.min(avance, meta), meta);
    }

    @Override
    @Transactional(readOnly = true)
    public MiMesDTO miMes(Long idUsuario, String mes) {
        YearMonth actual = YearMonth.now(reloj);
        YearMonth pedido;
        try {
            pedido = mes == null || mes.isBlank() ? actual : YearMonth.parse(mes.strip());
        } catch (DateTimeParseException e) {
            throw new IllegalArgumentException("El mes va como 2026-11");
        }
        if (pedido.isAfter(actual)) throw new IllegalArgumentException("Ese mes todavía no llega");

        LocalDateTime desde = pedido.minusMonths(1).atDay(1).atStartOfDay();
        List<Viaje> viajes = viajeRepository
                .findByUsuarioIdUsuarioAndInicioGreaterThanEqualOrderByInicioAsc(idUsuario, desde);
        List<Viaje> delMes = viajes.stream().filter(v -> YearMonth.from(v.getInicio()).equals(pedido)).toList();
        int anterior = (int) viajes.stream()
                .filter(v -> YearMonth.from(v.getInicio()).equals(pedido.minusMonths(1))).count();

        int minutos = delMes.stream()
                .mapToInt(v -> (int) Duration.between(v.getInicio(), v.getFin()).toMinutes()).sum();
        int dias = (int) delMes.stream().map(v -> v.getInicio().toLocalDate()).distinct().count();
        int lineas = (int) delMes.stream().filter(v -> v.getRuta() != null)
                .map(v -> v.getRuta().getIdRuta()).distinct().count();
        int compartidos = (int) delMes.stream().filter(ViajeServiceImpl::compartio).count();
        String lineaFavorita = masRepetido(delMes.stream()
                .filter(v -> v.getRuta() != null).map(v -> nombreDeLinea(v.getRuta())).toList());
        String destinoFavorito = masRepetido(delMes.stream()
                .map(Viaje::getLlegadaNombre).filter(n -> n != null && !n.isBlank()).toList());

        return new MiMesDTO(pedido.toString(), delMes.size(), minutos, dias, lineas, lineaFavorita,
                destinoFavorito, compartidos, compartidos * PUNTOS_POR_VIAJE_COMPARTIDO, anterior);
    }

    /** El valor que más se repite; a igual cantidad, el que apareció primero. */
    private static String masRepetido(List<String> valores) {
        Map<String, Long> cuenta = new LinkedHashMap<>();
        for (String v : valores) cuenta.merge(v, 1L, Long::sum);
        return cuenta.entrySet().stream()
                .max(Map.Entry.<String, Long>comparingByValue())
                .map(Map.Entry::getKey)
                .orElse(null);
    }

    private static String nombreDeLinea(Ruta ruta) {
        if (ruta.getCodigo() != null && !ruta.getCodigo().isBlank()) return ruta.getCodigo();
        if (ruta.getNombre() != null && !ruta.getNombre().isBlank()) return ruta.getNombre();
        return "línea " + ruta.getIdRuta();
    }

    @Override
    @Transactional
    public int borrarHistorial(Long idUsuario) {
        return viajeRepository.borrarDelUsuario(idUsuario);
    }
}

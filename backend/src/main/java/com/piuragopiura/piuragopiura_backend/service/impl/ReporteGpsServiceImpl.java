package com.piuragopiura.piuragopiura_backend.service.impl;

import com.piuragopiura.piuragopiura_backend.exception.LimiteFrecuenciaException;
import com.piuragopiura.piuragopiura_backend.exception.ReporteImplausibleException;
import com.piuragopiura.piuragopiura_backend.model.Paradero;
import com.piuragopiura.piuragopiura_backend.model.ReporteGps;
import com.piuragopiura.piuragopiura_backend.model.Ruta;
import com.piuragopiura.piuragopiura_backend.model.Usuario;
import com.piuragopiura.piuragopiura_backend.repository.ParaderoRepository;
import com.piuragopiura.piuragopiura_backend.repository.ReporteGpsRepository;
import com.piuragopiura.piuragopiura_backend.repository.RutaRepository;
import com.piuragopiura.piuragopiura_backend.repository.UsuarioRepository;
import com.piuragopiura.piuragopiura_backend.service.ReporteGpsService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.time.Clock;
import java.time.Duration;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

@Service
public class ReporteGpsServiceImpl implements ReporteGpsService {

    private final ReporteGpsRepository reporteGpsRepository;
    private final UsuarioRepository usuarioRepository;
    private final RutaRepository rutaRepository;
    private final ParaderoRepository paraderoRepository;
    private final int intervaloMinimoSegundos;
    private final double velocidadMaximaKmh;
    private final double toleranciaRecorridoMetros;
    private final Clock reloj;

    @Autowired
    public ReporteGpsServiceImpl(ReporteGpsRepository reporteGpsRepository,
                                 UsuarioRepository usuarioRepository,
                                 RutaRepository rutaRepository,
                                 ParaderoRepository paraderoRepository,
                                 @Value("${piurago.reportes.intervalo-minimo-segundos:3}") int intervaloMinimoSegundos,
                                 @Value("${piurago.reportes.velocidad-maxima-kmh:90}") double velocidadMaximaKmh,
                                 @Value("${piurago.reportes.tolerancia-recorrido-metros:600}") double toleranciaRecorridoMetros) {
        this(reporteGpsRepository, usuarioRepository, rutaRepository, paraderoRepository,
                intervaloMinimoSegundos, velocidadMaximaKmh, toleranciaRecorridoMetros, Clock.systemDefaultZone());
    }

    ReporteGpsServiceImpl(ReporteGpsRepository reporteGpsRepository,
                          UsuarioRepository usuarioRepository,
                          RutaRepository rutaRepository,
                          ParaderoRepository paraderoRepository,
                          int intervaloMinimoSegundos,
                          double velocidadMaximaKmh,
                          double toleranciaRecorridoMetros,
                          Clock reloj) {
        this.reporteGpsRepository = reporteGpsRepository;
        this.usuarioRepository = usuarioRepository;
        this.rutaRepository = rutaRepository;
        this.paraderoRepository = paraderoRepository;
        this.intervaloMinimoSegundos = intervaloMinimoSegundos;
        this.velocidadMaximaKmh = velocidadMaximaKmh;
        this.toleranciaRecorridoMetros = toleranciaRecorridoMetros;
        this.reloj = reloj;
    }

    @Override
    public ReporteGps registrarReporte(Long idUsuario, Long idRuta, BigDecimal latitud, BigDecimal longitud) {
        CoordenadasPeru.validar(latitud, longitud);

        Usuario usuario = usuarioRepository.findById(idUsuario)
            .orElseThrow(() -> new IllegalArgumentException("Usuario no encontrado: " + idUsuario));
        Ruta ruta = rutaRepository.findById(idRuta)
            .orElseThrow(() -> new IllegalArgumentException("Ruta no encontrada: " + idRuta));

        LocalDateTime ahora = LocalDateTime.now(reloj);
        validarFrecuenciaYVelocidad(idUsuario, latitud, longitud, ahora);
        validarDentroDelRecorrido(idRuta, latitud, longitud);

        ReporteGps reporte = new ReporteGps();
        reporte.setUsuario(usuario);
        reporte.setRuta(ruta);
        reporte.setLatitud(latitud);
        reporte.setLongitud(longitud);
        return reporteGpsRepository.save(reporte);
    }

    /**
     * Límite de frecuencia por usuario (429 con Retry-After) y salto de velocidad
     * imposible respecto al reporte anterior del mismo usuario (422).
     */
    private void validarFrecuenciaYVelocidad(Long idUsuario, BigDecimal lat, BigDecimal lng, LocalDateTime ahora) {
        Optional<ReporteGps> previoOpt =
                reporteGpsRepository.findFirstByUsuario_IdUsuarioOrderByFechaHoraDesc(idUsuario);
        if (previoOpt.isEmpty()) {
            return;
        }
        ReporteGps previo = previoOpt.get();
        long segundos = Duration.between(previo.getFechaHora(), ahora).getSeconds();
        if (segundos < 0) {
            return; // reloj corrido hacia atrás: no castigamos al usuario
        }
        if (segundos < intervaloMinimoSegundos) {
            int faltan = Math.max(1, (int) (intervaloMinimoSegundos - segundos));
            throw new LimiteFrecuenciaException(
                    "Demasiados reportes: esperá " + faltan + " s antes de volver a reportar.", faltan);
        }
        if (segundos > 0) {
            double metros = haversineMetros(
                    previo.getLatitud().doubleValue(), previo.getLongitud().doubleValue(),
                    lat.doubleValue(), lng.doubleValue());
            double velocidadKmh = (metros / segundos) * 3.6;
            if (velocidadKmh > velocidadMaximaKmh) {
                throw new ReporteImplausibleException(
                        "El reporte implica una velocidad imposible (" + Math.round(velocidadKmh)
                                + " km/h) desde tu reporte anterior.");
            }
        }
    }

    /**
     * El punto debe estar a menos de la tolerancia del recorrido de la línea
     * (polilínea de sus paraderos ordenados). Si la línea no tiene al menos dos
     * paraderos, no se valida.
     */
    private void validarDentroDelRecorrido(Long idRuta, BigDecimal lat, BigDecimal lng) {
        List<Paradero> paraderos = paraderoRepository.findByRuta_IdRutaOrderByOrdenSecuencialAsc(idRuta);
        if (paraderos.size() < 2) {
            return;
        }
        double metros = distanciaPuntoPolilineaMetros(lat.doubleValue(), lng.doubleValue(), paraderos);
        if (metros > toleranciaRecorridoMetros) {
            throw new ReporteImplausibleException(
                    "El punto está a " + Math.round(metros) + " m del recorrido de la línea.");
        }
    }

    @Override
    public List<ReporteGps> obtenerUltimos(Long idRuta, int limite) {
        return reporteGpsRepository.findByRuta_IdRutaOrderByFechaHoraDesc(idRuta, PageRequest.of(0, limite));
    }

    /** Tope defensivo de reportes que se leen para calcular el ETA de una ruta. */
    static final int MAX_REPORTES_RECIENTES = 200;

    @Override
    public List<ReporteGps> obtenerRecientes(Long idRuta, LocalDateTime desde) {
        return reporteGpsRepository.findByRuta_IdRutaAndFechaHoraAfterOrderByFechaHoraDesc(
                idRuta, desde, PageRequest.of(0, MAX_REPORTES_RECIENTES));
    }

    // --- Geometría (planar local; suficiente a escala de ciudad) ---

    private static final double METROS_POR_GRADO_LAT = 111_132.0;

    private static double haversineMetros(double lat1, double lng1, double lat2, double lng2) {
        double r = 6_371_000.0;
        double dLat = Math.toRadians(lat2 - lat1);
        double dLng = Math.toRadians(lng2 - lng1);
        double a = Math.sin(dLat / 2) * Math.sin(dLat / 2)
                + Math.cos(Math.toRadians(lat1)) * Math.cos(Math.toRadians(lat2))
                * Math.sin(dLng / 2) * Math.sin(dLng / 2);
        return r * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
    }

    private static double distanciaPuntoPolilineaMetros(double lat, double lng, List<Paradero> paraderos) {
        double metrosPorGradoLng = METROS_POR_GRADO_LAT * Math.cos(Math.toRadians(lat));
        double px = lng * metrosPorGradoLng;
        double py = lat * METROS_POR_GRADO_LAT;
        double minimo = Double.MAX_VALUE;
        for (int i = 0; i < paraderos.size() - 1; i++) {
            Paradero a = paraderos.get(i);
            Paradero b = paraderos.get(i + 1);
            double ax = a.getLongitud().doubleValue() * metrosPorGradoLng;
            double ay = a.getLatitud().doubleValue() * METROS_POR_GRADO_LAT;
            double bx = b.getLongitud().doubleValue() * metrosPorGradoLng;
            double by = b.getLatitud().doubleValue() * METROS_POR_GRADO_LAT;
            minimo = Math.min(minimo, distanciaPuntoSegmento(px, py, ax, ay, bx, by));
        }
        return minimo;
    }

    private static double distanciaPuntoSegmento(double px, double py,
                                                 double ax, double ay, double bx, double by) {
        double dx = bx - ax;
        double dy = by - ay;
        double largoCuadrado = dx * dx + dy * dy;
        if (largoCuadrado == 0.0) {
            return Math.hypot(px - ax, py - ay);
        }
        double t = ((px - ax) * dx + (py - ay) * dy) / largoCuadrado;
        t = Math.max(0.0, Math.min(1.0, t));
        double cx = ax + t * dx;
        double cy = ay + t * dy;
        return Math.hypot(px - cx, py - cy);
    }
}

package com.piuragopiura.piuragopiura_backend.service.impl;

import com.google.common.cache.Cache;
import com.google.common.util.concurrent.UncheckedExecutionException;
import com.piuragopiura.piuragopiura_backend.dto.EtaParaderoResponseDTO;
import com.piuragopiura.piuragopiura_backend.dto.EtaResponseDTO;
import com.piuragopiura.piuragopiura_backend.exception.RecursoNoEncontradoException;
import com.piuragopiura.piuragopiura_backend.model.HistoricoCongestion;
import com.piuragopiura.piuragopiura_backend.model.Paradero;
import com.piuragopiura.piuragopiura_backend.model.ReporteGps;
import com.piuragopiura.piuragopiura_backend.model.Ruta;
import com.piuragopiura.piuragopiura_backend.repository.HistoricoCongestionRepository;
import com.piuragopiura.piuragopiura_backend.repository.ParaderoRepository;
import com.piuragopiura.piuragopiura_backend.repository.RutaRepository;
import com.piuragopiura.piuragopiura_backend.service.EtaService;
import com.piuragopiura.piuragopiura_backend.service.ReporteGpsService;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;

import java.time.Duration;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ExecutionException;

@Service
public class EtaServiceImpl implements EtaService {

    private static final Logger log = LoggerFactory.getLogger(EtaServiceImpl.class);
    private static final double RADIO_TIERRA_KM = 6371.0;
    private static final ZoneId ZONA_LIMA = ZoneId.of("America/Lima");

    // SUPUESTOS: no provienen de datos reales, se pueden ajustar.
    private static final int FRECUENCIA_POR_DEFECTO_MIN = 12;
    private static final long MAX_ANTIGUEDAD_REPORTE_MIN = 5;
    /** Por debajo, el bus está detenido (semáforo, paradero, tráfico). */
    static final double VELOCIDAD_MINIMA_KMH = 3.0;
    /** Por encima, es ruido del GPS. */
    static final double VELOCIDAD_MAXIMA_KMH = 100.0;
    /** Velocidad típica de una combi en Piura cuando la línea no tiene histórico. */
    static final double VELOCIDAD_URBANA_POR_DEFECTO_KMH = 15.0;

    private final ReporteGpsService reporteGpsService;
    private final ParaderoRepository paraderoRepository;
    private final RutaRepository rutaRepository;
    private final HistoricoCongestionRepository historicoRepository;
    private final Cache<Long, EtaResponseDTO> etaCache;
    private final Cache<String, EtaParaderoResponseDTO> etaParaderoCache;
    private final int colaboradoresMinimos;

    public EtaServiceImpl(ReporteGpsService reporteGpsService,
                          ParaderoRepository paraderoRepository,
                          RutaRepository rutaRepository,
                          HistoricoCongestionRepository historicoRepository,
                          Cache<Long, EtaResponseDTO> etaCache,
                          Cache<String, EtaParaderoResponseDTO> etaParaderoCache,
                          @org.springframework.beans.factory.annotation.Value(
                                  "${piurago.eta.colaboradores-minimos:1}") int colaboradoresMinimos) {
        this.reporteGpsService = reporteGpsService;
        this.paraderoRepository = paraderoRepository;
        this.rutaRepository = rutaRepository;
        this.historicoRepository = historicoRepository;
        this.etaCache = etaCache;
        this.etaParaderoCache = etaParaderoCache;
        this.colaboradoresMinimos = colaboradoresMinimos;
    }

    /** "ALTA" con dos o más colaboradores corroborando; "BAJA" con uno o ninguno. */
    private static String confianzaDe(int numeroColaboradores) {
        return numeroColaboradores >= 2 ? "ALTA" : "BAJA";
    }

    @Override
    public EtaResponseDTO calcularEtaProximoParadero(Long idRuta) {
        // Se valida fuera de la caché: Guava envuelve las excepciones lanzadas dentro del loader.
        Ruta ruta = rutaRepository.findById(idRuta)
                .orElseThrow(() -> new IllegalArgumentException("Ruta no encontrada: " + idRuta));
        try {
            return etaCache.get(idRuta, () -> calcular(ruta));
        } catch (ExecutionException | UncheckedExecutionException e) {
            log.error("Error calculando ETA real para ruta {}; se devuelve ETA simulado", idRuta, e);
            return simular(ruta);
        }
    }

    @Override
    public EtaParaderoResponseDTO calcularEtaHaciaParadero(Long idRuta, Long idParadero) {
        Ruta ruta = rutaRepository.findById(idRuta)
                .orElseThrow(() -> new RecursoNoEncontradoException("Ruta no encontrada: " + idRuta));
        List<Paradero> paraderos = paraderoRepository.findByRuta_IdRutaOrderByOrdenSecuencialAsc(idRuta);
        int objetivoIdx = indiceDe(paraderos, idParadero);
        if (objetivoIdx < 0) {
            throw new RecursoNoEncontradoException(
                    "El paradero " + idParadero + " no pertenece a la ruta " + idRuta);
        }
        String clave = idRuta + ":" + idParadero;
        try {
            return etaParaderoCache.get(clave, () -> calcularHacia(ruta, paraderos, objetivoIdx));
        } catch (ExecutionException | UncheckedExecutionException e) {
            log.error("Error calculando ETA al paradero {} de la ruta {}; se devuelve SIMULADO",
                    idParadero, idRuta, e);
            return simularHacia(ruta, idParadero);
        }
    }

    /**
     * ETA hacia un paradero elegido: se usan las posiciones recientes de todos los
     * colaboradores de la línea. Se considera cada bus que todavía no pasó el
     * objetivo y se elige el que está a menor distancia a lo largo de la ruta (el
     * que llega primero). Sin buses acercándose: SIMULADO con la frecuencia.
     */
    private EtaParaderoResponseDTO calcularHacia(Ruta ruta, List<Paradero> paraderos, int objetivoIdx) {
        Long idRuta = ruta.getIdRuta();
        Paradero objetivo = paraderos.get(objetivoIdx);

        LocalDateTime desde = LocalDateTime.now().minusMinutes(MAX_ANTIGUEDAD_REPORTE_MIN);
        Map<Long, List<ReporteGps>> porBus = new LinkedHashMap<>();
        for (ReporteGps r : reporteGpsService.obtenerRecientes(idRuta, desde)) {
            porBus.computeIfAbsent(r.getUsuario().getIdUsuario(), k -> new ArrayList<>()).add(r);
        }

        ReporteGps mejorPos = null;
        List<ReporteGps> mejorTramo = null;
        double mejorDistanciaKm = Double.MAX_VALUE;
        for (List<ReporteGps> suyos : porBus.values()) {
            ReporteGps pos = suyos.get(0);
            int cercanoIdx = indiceParaderoMasCercano(paraderos, pos);
            if (cercanoIdx > objetivoIdx) {
                continue; // el bus ya pasó el paradero elegido
            }
            double dist = distanciaRutaKm(paraderos, pos, cercanoIdx, objetivoIdx);
            if (dist < mejorDistanciaKm) {
                mejorDistanciaKm = dist;
                mejorPos = pos;
                mejorTramo = suyos;
            }
        }

        int numeroColaboradores = porBus.size();
        if (mejorPos == null || numeroColaboradores < colaboradoresMinimos) {
            return simularHacia(ruta, objetivo.getIdParadero());
        }

        double velocidadKmh = velocidadDeBus(mejorTramo, idRuta);
        double minutos = (mejorDistanciaKm / velocidadKmh) * 60;
        long edadSeg = Math.max(0,
                Duration.between(mejorPos.getFechaHora(), LocalDateTime.now()).toSeconds());

        log.info("ETA REAL al paradero {} de la ruta {}: {} min ({} buses)",
                objetivo.getIdParadero(), idRuta, minutos, porBus.size());

        return new EtaParaderoResponseDTO(idRuta, objetivo.getIdParadero(), minutos, "REAL",
                numeroColaboradores, edadSeg, velocidadKmh, null,
                numeroColaboradores, confianzaDe(numeroColaboradores));
    }

    private int indiceDe(List<Paradero> paraderos, Long idParadero) {
        for (int i = 0; i < paraderos.size(); i++) {
            if (paraderos.get(i).getIdParadero().equals(idParadero)) {
                return i;
            }
        }
        return -1;
    }

    private int indiceParaderoMasCercano(List<Paradero> paraderos, ReporteGps pos) {
        int mejor = 0;
        double mejorD = Double.MAX_VALUE;
        for (int i = 0; i < paraderos.size(); i++) {
            double d = distanciaKm(pos, paraderos.get(i));
            if (d < mejorD) {
                mejorD = d;
                mejor = i;
            }
        }
        return mejor;
    }

    /**
     * Distancia a lo largo de la ruta (no en línea recta): del bus a su paradero
     * más cercano, más los tramos entre paraderos consecutivos hasta el objetivo.
     */
    private double distanciaRutaKm(List<Paradero> paraderos, ReporteGps pos, int cercanoIdx, int objetivoIdx) {
        double total = distanciaKm(pos, paraderos.get(cercanoIdx));
        for (int i = cercanoIdx; i < objetivoIdx; i++) {
            total += distanciaEntreParaderos(paraderos.get(i), paraderos.get(i + 1));
        }
        return total;
    }

    private double distanciaEntreParaderos(Paradero a, Paradero b) {
        return distanciaHaversine(
                a.getLatitud().doubleValue(), a.getLongitud().doubleValue(),
                b.getLatitud().doubleValue(), b.getLongitud().doubleValue());
    }

    /** Velocidad del bus: la de su tramo si es válida; si no, la histórica/por defecto. */
    private double velocidadDeBus(List<ReporteGps> tramo, Long idRuta) {
        if (tramo.size() >= 2) {
            double v = velocidadDelTramo(tramo.get(1), tramo.get(0));
            if (v >= VELOCIDAD_MINIMA_KMH && v <= VELOCIDAD_MAXIMA_KMH) {
                return v;
            }
        }
        return velocidadHistorica(idRuta);
    }

    private EtaParaderoResponseDTO simularHacia(Ruta ruta, Long idParadero) {
        int frecuencia = (ruta.getFrecuenciaMinutos() != null && ruta.getFrecuenciaMinutos() > 0)
                ? ruta.getFrecuenciaMinutos()
                : FRECUENCIA_POR_DEFECTO_MIN;
        return new EtaParaderoResponseDTO(ruta.getIdRuta(), idParadero, (double) frecuencia,
                "SIMULADO", 0, null, null, frecuencia, 0, "BAJA");
    }

    /**
     * ETA REAL: hace falta que un pasajero de la línea esté compartiendo su viaje
     * (dos reportes suyos en los últimos 5 minutos). Con su posición se elige el
     * siguiente paradero hacia donde va el bus. La velocidad es la del momento; si
     * el bus está detenido o la medida es ruido, la típica de la línea a esta hora
     * (histórico de congestión). Sin pasajeros compartiendo: SIMULADO.
     */
    private EtaResponseDTO calcular(Ruta ruta) {
        Long idRuta = ruta.getIdRuta();

        LocalDateTime desde = LocalDateTime.now().minusMinutes(MAX_ANTIGUEDAD_REPORTE_MIN);
        List<ReporteGps> recientes = reporteGpsService.obtenerRecientes(idRuta, desde);
        int numeroColaboradores = (int) recientes.stream()
                .map(r -> r.getUsuario().getIdUsuario()).distinct().count();
        ReporteGps[] tramo = ultimoTramoDeUnPasajero(recientes);
        if (tramo == null || numeroColaboradores < colaboradoresMinimos) {
            return simular(ruta);
        }
        ReporteGps reciente = tramo[0];
        ReporteGps anterior = tramo[1];

        List<Paradero> paraderos = paraderoRepository.findByRuta_IdRutaOrderByOrdenSecuencialAsc(idRuta);
        if (paraderos.isEmpty()) {
            return simular(ruta);
        }

        double velocidadKmh = velocidadDelTramo(anterior, reciente);
        if (velocidadKmh < VELOCIDAD_MINIMA_KMH || velocidadKmh > VELOCIDAD_MAXIMA_KMH) {
            velocidadKmh = velocidadHistorica(idRuta);
        }

        Paradero siguiente = siguienteParadero(paraderos, anterior, reciente);
        double minutosEstimados = (distanciaKm(reciente, siguiente) / velocidadKmh) * 60;

        log.info("ETA REAL ruta {}: {} min al paradero {}", idRuta, minutosEstimados, siguiente.getIdParadero());

        return new EtaResponseDTO(idRuta, siguiente.getIdParadero(), minutosEstimados, velocidadKmh,
                "REAL", numeroColaboradores, confianzaDe(numeroColaboradores));
    }

    /**
     * Los dos últimos reportes [reciente, anterior] de un mismo pasajero: el que
     * reportó más recientemente y tiene al menos dos. Los reportes llegan del más
     * nuevo al más viejo. Así no se mezclan buses distintos de la misma línea.
     */
    private ReporteGps[] ultimoTramoDeUnPasajero(List<ReporteGps> reportes) {
        Map<Long, List<ReporteGps>> porPasajero = new LinkedHashMap<>();
        for (ReporteGps r : reportes) {
            porPasajero.computeIfAbsent(r.getUsuario().getIdUsuario(), k -> new ArrayList<>()).add(r);
        }
        for (List<ReporteGps> suyos : porPasajero.values()) {
            if (suyos.size() >= 2) {
                return new ReporteGps[] {suyos.get(0), suyos.get(1)};
            }
        }
        return null;
    }

    private double velocidadDelTramo(ReporteGps anterior, ReporteGps reciente) {
        double horas = Duration.between(anterior.getFechaHora(), reciente.getFechaHora()).toSeconds() / 3600.0;
        if (horas <= 0) {
            return 0;
        }
        return distanciaHaversine(
                anterior.getLatitud().doubleValue(), anterior.getLongitud().doubleValue(),
                reciente.getLatitud().doubleValue(), reciente.getLongitud().doubleValue()) / horas;
    }

    /** Velocidad típica de la línea en la franja y el día actuales, o la urbana por defecto. */
    private double velocidadHistorica(Long idRuta) {
        LocalDateTime ahora = LocalDateTime.now();
        return historicoRepository
                .findByRuta_IdRutaAndFranjaHorariaAndDiaSemanaAndParaderoIsNull(
                        idRuta, FranjaHoraria.franjaDe(ahora), FranjaHoraria.diaDe(ahora))
                .map(HistoricoCongestion::getVelocidadPromedio)
                .map(v -> v.doubleValue())
                .filter(v -> v >= VELOCIDAD_MINIMA_KMH)
                .orElse(VELOCIDAD_URBANA_POR_DEFECTO_KMH);
    }

    /**
     * El paradero más cercano entre aquellos a los que el bus se está acercando
     * (vale en la ida y en la vuelta). Si está detenido, el más cercano.
     */
    private Paradero siguienteParadero(List<Paradero> paraderos, ReporteGps anterior, ReporteGps reciente) {
        Paradero mejor = null;
        for (Paradero p : paraderos) {
            boolean seAcerca = distanciaKm(reciente, p) < distanciaKm(anterior, p);
            if (seAcerca && (mejor == null || distanciaKm(reciente, p) < distanciaKm(reciente, mejor))) {
                mejor = p;
            }
        }
        if (mejor != null) {
            return mejor;
        }
        Paradero cercano = paraderos.get(0);
        for (Paradero p : paraderos) {
            if (distanciaKm(reciente, p) < distanciaKm(reciente, cercano)) {
                cercano = p;
            }
        }
        return cercano;
    }

    private double distanciaKm(ReporteGps r, Paradero p) {
        return distanciaHaversine(
                r.getLatitud().doubleValue(), r.getLongitud().doubleValue(),
                p.getLatitud().doubleValue(), p.getLongitud().doubleValue());
    }

    private EtaResponseDTO simular(Ruta ruta) {
        int frecuencia = (ruta.getFrecuenciaMinutos() != null && ruta.getFrecuenciaMinutos() > 0)
                ? ruta.getFrecuenciaMinutos()
                : FRECUENCIA_POR_DEFECTO_MIN;

        LocalTime ahora = LocalTime.now(ZONA_LIMA);
        int minutosDelDia = ahora.getHour() * 60 + ahora.getMinute();
        int desfase = (int) (ruta.getIdRuta() % frecuencia); // evita que todas las rutas coincidan
        int minutos = frecuencia - ((minutosDelDia + desfase) % frecuencia);

        log.debug("ETA SIMULADO ruta {}: {} min (frecuencia {} min)", ruta.getIdRuta(), minutos, frecuencia);

        return new EtaResponseDTO(ruta.getIdRuta(), null, (double) minutos, null, "SIMULADO", 0, "BAJA");
    }

    private double distanciaHaversine(double lat1, double lon1, double lat2, double lon2) {
        double dLat = Math.toRadians(lat2 - lat1);
        double dLon = Math.toRadians(lon2 - lon1);
        double a = Math.sin(dLat / 2) * Math.sin(dLat / 2)
                + Math.cos(Math.toRadians(lat1)) * Math.cos(Math.toRadians(lat2))
                * Math.sin(dLon / 2) * Math.sin(dLon / 2);
        double c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
        return RADIO_TIERRA_KM * c;
    }
}
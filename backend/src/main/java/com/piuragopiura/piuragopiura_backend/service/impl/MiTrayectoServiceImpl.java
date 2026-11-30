package com.piuragopiura.piuragopiura_backend.service.impl;

import com.piuragopiura.piuragopiura_backend.dto.MiTrayectoDTO;
import com.piuragopiura.piuragopiura_backend.repository.HistoricoCongestionRepository;
import com.piuragopiura.piuragopiura_backend.repository.ViajeRepository;
import com.piuragopiura.piuragopiura_backend.service.MiTrayectoService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import com.piuragopiura.piuragopiura_backend.model.HistoricoCongestion;
import com.piuragopiura.piuragopiura_backend.model.Ruta;
import com.piuragopiura.piuragopiura_backend.model.Viaje;
import org.springframework.transaction.annotation.Transactional;

import java.math.RoundingMode;
import java.time.Clock;
import java.time.DayOfWeek;
import java.time.Duration;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;

@Service
public class MiTrayectoServiceImpl implements MiTrayectoService {

    private final ViajeRepository viajeRepository;
    private final HistoricoCongestionRepository historicoRepository;
    private final Clock reloj;

    @Autowired
    public MiTrayectoServiceImpl(ViajeRepository viajeRepository, HistoricoCongestionRepository historicoRepository) {
        this(viajeRepository, historicoRepository, Clock.system(ZoneId.of("America/Lima")));
    }

    MiTrayectoServiceImpl(ViajeRepository viajeRepository, HistoricoCongestionRepository historicoRepository,
                          Clock reloj) {
        this.viajeRepository = viajeRepository;
        this.historicoRepository = historicoRepository;
        this.reloj = reloj;
    }

    /** Viajes que se miran hacia atrás. */
    static final int DIAS_DE_HISTORIAL = 60;
    /** Viajes iguales que hacen falta para darlo por aprendido. */
    static final int VIAJES_PARA_APRENDER = 3;
    /** Un viaje es "de esta hora" si empezó a no más de esto de la hora actual. */
    static final int MINUTOS_DE_VENTANA = 90;

    private static final DateTimeFormatter HORA = DateTimeFormatter.ofPattern("H:mm");

    @Override
    @Transactional(readOnly = true)
    public Optional<MiTrayectoDTO> deAhora(Long idUsuario) {
        LocalDateTime ahora = LocalDateTime.now(reloj);
        List<Viaje> deEstaHora = viajeRepository
                .findByUsuarioIdUsuarioAndInicioGreaterThanEqualOrderByInicioAsc(
                        idUsuario, ahora.minusDays(DIAS_DE_HISTORIAL))
                .stream()
                .filter(MiTrayectoServiceImpl::tienePartidaYLlegada)
                .filter(v -> finDeSemana(v.getInicio()) == finDeSemana(ahora))
                .filter(v -> Math.abs(minutoDelDia(v.getInicio()) - minutoDelDia(ahora)) <= MINUTOS_DE_VENTANA)
                .toList();

        // El trayecto (partida y llegada) más repetido; a igual cantidad, el más reciente.
        Map<String, List<Viaje>> porTrayecto = new LinkedHashMap<>();
        for (Viaje v : deEstaHora) porTrayecto.computeIfAbsent(clave(v), k -> new ArrayList<>()).add(v);
        List<Viaje> trayecto = porTrayecto.values().stream()
                .max(Comparator.<List<Viaje>>comparingInt(List::size)
                        .thenComparing(l -> l.get(l.size() - 1).getInicio()))
                .orElse(List.of());
        if (trayecto.size() < VIAJES_PARA_APRENDER) return Optional.empty();

        LocalTime horaHabitual = redondearA5(LocalTime.ofSecondOfDay(
                mediana(trayecto.stream().map(v -> minutoDelDia(v.getInicio())).toList()) * 60L));
        LocalDateTime cuando = ahora.with(horaHabitual);
        String franja = FranjaHoraria.franjaDe(cuando);
        String dia = FranjaHoraria.diaDe(ahora);

        Map<Long, List<Viaje>> porLinea = new LinkedHashMap<>();
        for (Viaje v : trayecto) {
            if (v.getRuta() != null) porLinea.computeIfAbsent(v.getRuta().getIdRuta(), k -> new ArrayList<>()).add(v);
        }
        List<MiTrayectoDTO.Linea> lineas = porLinea.values().stream()
                .sorted(Comparator.<List<Viaje>>comparingInt(List::size).reversed())
                .map(l -> linea(l, franja, dia))
                .toList();
        if (lineas.isEmpty()) return Optional.empty();

        MiTrayectoDTO.Linea deSiempre = lineas.get(0);
        MiTrayectoDTO.Linea mejor = lineas.stream()
                .filter(l -> l.velocidadPromedio() != null)
                .max(Comparator.comparing(MiTrayectoDTO.Linea::velocidadPromedio))
                .orElse(deSiempre);
        int demora = mejor.demoraPromedio() == null ? 0
                : mejor.demoraPromedio().setScale(0, RoundingMode.HALF_UP).intValue();
        LocalTime salida = horaHabitual.minusMinutes(Math.max(demora, 0));

        Viaje ultimo = trayecto.get(trayecto.size() - 1);
        return Optional.of(new MiTrayectoDTO(
                ultimo.getPartidaNombre(), ultimo.getPartidaLatitud(), ultimo.getPartidaLongitud(),
                ultimo.getLlegadaNombre(), ultimo.getLlegadaLatitud(), ultimo.getLlegadaLongitud(),
                trayecto.size(), horaHabitual, salida, mejor.idRuta(),
                consejo(deSiempre, mejor, horaHabitual, salida, demora), lineas));
    }

    private MiTrayectoDTO.Linea linea(List<Viaje> viajes, String franja, String dia) {
        Ruta ruta = viajes.get(0).getRuta();
        int minutos = mediana(viajes.stream()
                .map(v -> (int) Duration.between(v.getInicio(), v.getFin()).toMinutes()).toList());
        Optional<HistoricoCongestion> h = historicoRepository
                .findByRuta_IdRutaAndFranjaHorariaAndDiaSemanaAndParaderoIsNull(ruta.getIdRuta(), franja, dia);
        return new MiTrayectoDTO.Linea(ruta.getIdRuta(), nombreDeLinea(ruta), viajes.size(), minutos,
                h.map(HistoricoCongestion::getNivelCongestion).orElse(null),
                h.map(HistoricoCongestion::getVelocidadPromedio).orElse(null),
                h.map(HistoricoCongestion::getDemoraPromedio).orElse(null));
    }

    private static String consejo(MiTrayectoDTO.Linea deSiempre, MiTrayectoDTO.Linea mejor,
                                  LocalTime horaHabitual, LocalTime salida, int demora) {
        if (!mejor.idRuta().equals(deSiempre.idRuta())) {
            int ahorro = deSiempre.minutosHabituales() - mejor.minutosHabituales();
            return "A esta hora la " + deSiempre.codigo() + " suele ir lenta. Sal a las " + HORA.format(salida)
                    + " y toma la " + mejor.codigo() + (ahorro >= 1 ? ": llegas " + ahorro + " min antes." : ".");
        }
        if (demora >= 1) {
            return "A esta hora la " + mejor.codigo() + " suele demorar " + demora + " min más: sal a las "
                    + HORA.format(salida) + ".";
        }
        return "Sueles salir a las " + HORA.format(horaHabitual) + " y tomar la " + mejor.codigo() + ".";
    }

    /** El código ("RD-10"); si la línea no lo tiene, su nombre. */
    private static String nombreDeLinea(Ruta ruta) {
        if (ruta.getCodigo() != null && !ruta.getCodigo().isBlank()) return ruta.getCodigo();
        if (ruta.getNombre() != null && !ruta.getNombre().isBlank()) return ruta.getNombre();
        return "línea " + ruta.getIdRuta();
    }

    private static boolean tienePartidaYLlegada(Viaje v) {
        return v.getPartidaLatitud() != null && v.getPartidaLongitud() != null
                && v.getLlegadaLatitud() != null && v.getLlegadaLongitud() != null;
    }

    private static String clave(Viaje v) {
        return v.getPartidaLatitud().stripTrailingZeros().toPlainString() + ","
                + v.getPartidaLongitud().stripTrailingZeros().toPlainString() + ">"
                + v.getLlegadaLatitud().stripTrailingZeros().toPlainString() + ","
                + v.getLlegadaLongitud().stripTrailingZeros().toPlainString();
    }

    private static boolean finDeSemana(LocalDateTime t) {
        return t.getDayOfWeek() == DayOfWeek.SATURDAY || t.getDayOfWeek() == DayOfWeek.SUNDAY;
    }

    private static int minutoDelDia(LocalDateTime t) {
        return t.getHour() * 60 + t.getMinute();
    }

    private static int mediana(List<Integer> valores) {
        List<Integer> orden = valores.stream().sorted().toList();
        int n = orden.size();
        return n % 2 == 1 ? orden.get(n / 2) : (orden.get(n / 2 - 1) + orden.get(n / 2)) / 2;
    }

    private static LocalTime redondearA5(LocalTime t) {
        int minutos = (int) Math.round((t.getHour() * 60 + t.getMinute()) / 5.0) * 5;
        return LocalTime.of((minutos / 60) % 24, minutos % 60);
    }
}

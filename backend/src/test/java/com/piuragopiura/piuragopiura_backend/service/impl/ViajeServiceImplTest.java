package com.piuragopiura.piuragopiura_backend.service.impl;

import com.piuragopiura.piuragopiura_backend.dto.ViajeRequestDTO;
import com.piuragopiura.piuragopiura_backend.exception.RecursoNoEncontradoException;
import com.piuragopiura.piuragopiura_backend.exception.SoloRegistradosException;
import com.piuragopiura.piuragopiura_backend.model.Paradero;
import com.piuragopiura.piuragopiura_backend.model.Ruta;
import com.piuragopiura.piuragopiura_backend.model.UsuarioAnonimo;
import com.piuragopiura.piuragopiura_backend.model.UsuarioRegistrado;
import com.piuragopiura.piuragopiura_backend.model.Viaje;
import com.piuragopiura.piuragopiura_backend.repository.ParaderoRepository;
import com.piuragopiura.piuragopiura_backend.repository.ReporteGpsRepository;
import com.piuragopiura.piuragopiura_backend.repository.RutaRepository;
import com.piuragopiura.piuragopiura_backend.repository.UsuarioRepository;
import com.piuragopiura.piuragopiura_backend.repository.ViajeRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.mockito.junit.jupiter.MockitoSettings;
import org.mockito.quality.Strictness;

import java.math.BigDecimal;
import java.time.Clock;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
@MockitoSettings(strictness = Strictness.LENIENT)
class ViajeServiceImplTest {

    private static final ZoneId LIMA = ZoneId.of("America/Lima");
    /** Martes 1 de diciembre de 2026, 7:40 en Lima. */
    private static final LocalDateTime AHORA = LocalDateTime.of(2026, 12, 1, 7, 40);

    @Mock private ViajeRepository viajeRepository;
    @Mock private UsuarioRepository usuarioRepository;
    @Mock private RutaRepository rutaRepository;
    @Mock private ParaderoRepository paraderoRepository;
    @Mock private ReporteGpsRepository reporteGpsRepository;

    private ViajeServiceImpl service;
    private UsuarioRegistrado carla;
    private Ruta rd10;
    private Paradero grau;
    private Paradero utp;

    @BeforeEach
    void setUp() {
        service = new ViajeServiceImpl(viajeRepository, usuarioRepository, rutaRepository, paraderoRepository,
                reporteGpsRepository, Clock.fixed(AHORA.atZone(LIMA).toInstant(), LIMA));
        carla = new UsuarioRegistrado();
        carla.setIdUsuario(7L);
        rd10 = new Ruta();
        rd10.setIdRuta(10L);
        grau = paradero(101L, rd10);
        utp = paradero(102L, rd10);
        when(usuarioRepository.findById(7L)).thenReturn(Optional.of(carla));
        when(rutaRepository.findById(10L)).thenReturn(Optional.of(rd10));
        when(paraderoRepository.findById(101L)).thenReturn(Optional.of(grau));
        when(paraderoRepository.findById(102L)).thenReturn(Optional.of(utp));
        when(viajeRepository.save(any())).thenAnswer(i -> i.getArgument(0));
    }

    private static Paradero paradero(long id, Ruta ruta) {
        Paradero p = new Paradero();
        p.setIdParadero(id);
        p.setRuta(ruta);
        return p;
    }

    private static ViajeRequestDTO viaje(Long subida, Long bajada, String partida, String latPartida,
                                         String lonPartida, Integer minutos) {
        return new ViajeRequestDTO(10L, subida, bajada,
                partida, latPartida == null ? null : new BigDecimal(latPartida),
                lonPartida == null ? null : new BigDecimal(lonPartida),
                "UTP", new BigDecimal("-5.178912"), new BigDecimal("-80.654321"), minutos);
    }

    @Test
    void registraElViajeQueTerminaAhoraConSuPartidaYLlegada() {
        when(reporteGpsRepository.countByUsuario_IdUsuarioAndRuta_IdRutaAndFechaHoraBetween(
                7L, 10L, AHORA.minusMinutes(25), AHORA)).thenReturn(14L);

        Viaje v = service.registrar(7L, viaje(101L, 102L, "  Casa  ", "-5.194490", "-80.632820", 25));

        assertThat(v.getUsuario()).isSameAs(carla);
        assertThat(v.getRuta()).isSameAs(rd10);
        assertThat(v.getParaderoSubida()).isSameAs(grau);
        assertThat(v.getParaderoBajada()).isSameAs(utp);
        assertThat(v.getFin()).isEqualTo(AHORA);
        assertThat(v.getInicio()).isEqualTo(AHORA.minusMinutes(25));
        assertThat(v.getReportesGps()).isEqualTo(14);
        assertThat(v.getPartidaNombre()).isEqualTo("Casa");
        assertThat(v.getLlegadaNombre()).isEqualTo("UTP");
        verify(viajeRepository).save(v);
    }

    @Test
    void laPartidaYLaLlegadaSeGuardanRedondeadasACienMetros() {
        Viaje v = service.registrar(7L, viaje(null, null, "Casa", "-5.194490", "-80.632820", 25));

        assertThat(v.getPartidaLatitud()).isEqualByComparingTo("-5.194");
        assertThat(v.getPartidaLongitud()).isEqualByComparingTo("-80.633");
        assertThat(v.getLlegadaLatitud()).isEqualByComparingTo("-5.179");
        assertThat(v.getLlegadaLongitud()).isEqualByComparingTo("-80.654");
        assertThat(v.getParaderoSubida()).isNull();
    }

    @Test
    void laPartidaEsOpcionalPeroVaCompleta() {
        Viaje v = service.registrar(7L, viaje(null, null, null, null, null, 25));
        assertThat(v.getPartidaNombre()).isNull();
        assertThat(v.getPartidaLatitud()).isNull();

        assertThatThrownBy(() -> service.registrar(7L, viaje(null, null, "Casa", "-5.19", null, 25)))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessage("La partida necesita latitud y longitud");
        assertThatThrownBy(() -> service.registrar(7L, viaje(null, null, "Madrid", "40.4", "-3.7", 25)))
                .isInstanceOf(IllegalArgumentException.class);
    }

    @Test
    void elNombreDeUnLugarSeRecortaA80Caracteres() {
        Viaje v = service.registrar(7L, viaje(null, null, "x".repeat(100), "-5.19", "-80.63", 25));

        assertThat(v.getPartidaNombre()).hasSize(80);
    }

    @Test
    void laDuracionVaDe1A240Minutos() {
        for (Integer minutos : new Integer[] {0, 241, -5}) {
            assertThatThrownBy(() -> service.registrar(7L, viaje(null, null, null, null, null, minutos)))
                    .isInstanceOf(IllegalArgumentException.class)
                    .hasMessage("La duración del viaje debe estar entre 1 y 240 minutos");
        }
        verify(viajeRepository, never()).save(any());
    }

    @Test
    void losParaderosTienenQueSerDeLaLinea() {
        Paradero deOtraLinea = paradero(201L, new Ruta());
        when(paraderoRepository.findById(201L)).thenReturn(Optional.of(deOtraLinea));

        assertThatThrownBy(() -> service.registrar(7L, viaje(201L, 102L, null, null, null, 25)))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessage("El paradero 201 no es de la línea 10");
        verify(viajeRepository, never()).save(any());
    }

    @Test
    void unaLineaQueNoExisteResponde404() {
        when(rutaRepository.findById(99L)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> service.registrar(7L, new ViajeRequestDTO(99L, null, null,
                null, null, null, null, null, null, 25)))
                .isInstanceOf(RecursoNoEncontradoException.class);
    }

    @Test
    void elAnonimoNoTieneHistorial() {
        UsuarioAnonimo anonimo = new UsuarioAnonimo();
        anonimo.setIdUsuario(8L);
        when(usuarioRepository.findById(8L)).thenReturn(Optional.of(anonimo));

        assertThatThrownBy(() -> service.registrar(8L, viaje(null, null, null, null, null, 25)))
                .isInstanceOf(SoloRegistradosException.class);
        verify(viajeRepository, never()).save(any());
    }

    @Test
    void noRegistraMasDe30ViajesPorDia() {
        when(viajeRepository.countByUsuarioIdUsuarioAndInicioGreaterThanEqual(7L, AHORA.toLocalDate().atStartOfDay()))
                .thenReturn(30L);

        assertThatThrownBy(() -> service.registrar(7L, viaje(null, null, null, null, null, 25)))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessage("Ya registraste 30 viajes hoy");
        verify(viajeRepository, never()).save(any());
    }

    @Test
    void borrarMiHistorialDiceCuantosBorro() {
        when(viajeRepository.borrarDelUsuario(7L)).thenReturn(12);

        assertThat(service.borrarHistorial(7L)).isEqualTo(12);
    }

    // ---------- Mi aporte: puntos e insignias ----------

    private Ruta linea(long id, String codigo) {
        Ruta r = new Ruta();
        r.setIdRuta(id);
        r.setCodigo(codigo);
        return r;
    }

    private Viaje hecho(Ruta ruta, LocalDateTime inicio, int reportes) {
        Viaje v = new Viaje();
        v.setUsuario(carla);
        v.setRuta(ruta);
        v.setInicio(inicio);
        v.setFin(inicio.plusMinutes(20));
        v.setReportesGps(reportes);
        return v;
    }

    private void conHistorial(Viaje... viajes) {
        when(viajeRepository.findByUsuarioIdUsuarioOrderByInicioAsc(7L)).thenReturn(java.util.List.of(viajes));
    }

    private static com.piuragopiura.piuragopiura_backend.dto.AporteDTO.Insignia insignia(
            com.piuragopiura.piuragopiura_backend.dto.AporteDTO aporte, String codigo) {
        return aporte.insignias().stream().filter(i -> i.codigo().equals(codigo)).findFirst().orElseThrow();
    }

    @Test
    void sinViajesTodoEnCeroConLasMetasALaVista() {
        conHistorial();

        var aporte = service.aporte(7L);

        assertThat(aporte.puntos()).isZero();
        assertThat(aporte.viajes()).isZero();
        assertThat(aporte.insignias()).extracting(i -> i.codigo())
                .containsExactly("PRIMER_APORTE", "GUIA_DE_LINEA", "MADRUGADOR", "CONSTANTE", "EXPLORADOR");
        assertThat(aporte.insignias()).extracting(i -> i.meta()).containsExactly(1, 10, 5, 7, 5);
        assertThat(aporte.insignias()).noneMatch(i -> i.obtenida());
        assertThat(insignia(aporte, "GUIA_DE_LINEA").nombre()).isEqualTo("Guía de tu línea");
    }

    @Test
    void sumaDiezPuntosPorCadaViajeCompartiendoElGps() {
        LocalDateTime lunes = LocalDateTime.of(2026, 11, 30, 8, 0);
        conHistorial(hecho(rd10, lunes, 14), hecho(rd10, lunes.plusHours(2), 2), hecho(rd10, lunes.plusHours(4), 3));

        var aporte = service.aporte(7L);

        // Con menos de 3 reportes no cuenta como compartido.
        assertThat(aporte.viajes()).isEqualTo(3);
        assertThat(aporte.viajesCompartidos()).isEqualTo(2);
        assertThat(aporte.puntos()).isEqualTo(20);
        assertThat(insignia(aporte, "PRIMER_APORTE").obtenida()).isTrue();
    }

    @Test
    void guiaDeLaLineaDondeMasCompartio() {
        rd10.setCodigo("RD-10");
        Ruta i18 = linea(18L, "I-18");
        LocalDateTime dia = LocalDateTime.of(2026, 11, 1, 8, 0);
        Viaje[] viajes = new Viaje[14];
        for (int k = 0; k < 10; k++) viajes[k] = hecho(rd10, dia.plusDays(k), 5);
        for (int k = 10; k < 14; k++) viajes[k] = hecho(i18, dia.plusDays(k), 5);
        conHistorial(viajes);

        var guia = insignia(service.aporte(7L), "GUIA_DE_LINEA");

        assertThat(guia.nombre()).isEqualTo("Guía de la RD-10");
        assertThat(guia.obtenida()).isTrue();
        assertThat(guia.progreso()).isEqualTo(10);
    }

    @Test
    void laGuiaMuestraElAvanceEnSuMejorLinea() {
        rd10.setCodigo("RD-10");
        LocalDateTime dia = LocalDateTime.of(2026, 11, 1, 8, 0);
        conHistorial(hecho(rd10, dia, 5), hecho(rd10, dia.plusDays(1), 5), hecho(rd10, dia.plusDays(2), 1));

        var guia = insignia(service.aporte(7L), "GUIA_DE_LINEA");

        assertThat(guia.nombre()).isEqualTo("Guía de la RD-10");
        assertThat(guia.obtenida()).isFalse();
        assertThat(guia.progreso()).isEqualTo(2);
    }

    @Test
    void madrugadorCuentaLosViajesCompartidosAntesDeLas7() {
        LocalDateTime dia = LocalDateTime.of(2026, 11, 1, 6, 30);
        Viaje[] viajes = new Viaje[6];
        for (int k = 0; k < 4; k++) viajes[k] = hecho(rd10, dia.plusDays(k), 5);
        viajes[4] = hecho(rd10, LocalDateTime.of(2026, 11, 10, 7, 0), 5); // a las 7 ya no
        viajes[5] = hecho(rd10, LocalDateTime.of(2026, 11, 11, 6, 0), 1); // sin compartir no
        conHistorial(viajes);

        var madrugador = insignia(service.aporte(7L), "MADRUGADOR");
        assertThat(madrugador.progreso()).isEqualTo(4);
        assertThat(madrugador.obtenida()).isFalse();
    }

    @Test
    void constanteCuentaDiasDistintosCompartiendo() {
        LocalDateTime dia = LocalDateTime.of(2026, 11, 1, 8, 0);
        Viaje[] viajes = new Viaje[8];
        for (int k = 0; k < 7; k++) viajes[k] = hecho(rd10, dia.plusDays(k), 5);
        viajes[7] = hecho(rd10, dia.plusHours(9), 5); // mismo día que el primero
        conHistorial(viajes);

        var constante = insignia(service.aporte(7L), "CONSTANTE");
        assertThat(constante.progreso()).isEqualTo(7);
        assertThat(constante.obtenida()).isTrue();
    }

    @Test
    void exploradorCuentaLineasDistintasAunqueNoComparta() {
        LocalDateTime dia = LocalDateTime.of(2026, 11, 1, 8, 0);
        conHistorial(hecho(linea(1, "A"), dia, 0), hecho(linea(2, "B"), dia.plusDays(1), 0),
                hecho(linea(3, "C"), dia.plusDays(2), 0), hecho(linea(4, "D"), dia.plusDays(3), 0),
                hecho(linea(4, "D"), dia.plusDays(4), 0), hecho(linea(5, "E"), dia.plusDays(5), 0));

        var explorador = insignia(service.aporte(7L), "EXPLORADOR");
        assertThat(explorador.progreso()).isEqualTo(5);
        assertThat(explorador.obtenida()).isTrue();
    }

    // ---------- Tu mes en PiuraGo ----------

    private void conHistorialDesde(Viaje... viajes) {
        when(viajeRepository.findByUsuarioIdUsuarioAndInicioGreaterThanEqualOrderByInicioAsc(eq(7L), any()))
                .thenReturn(java.util.List.of(viajes));
    }

    private Viaje hacia(Ruta ruta, LocalDateTime inicio, int reportes, String llegada) {
        Viaje v = hecho(ruta, inicio, reportes);
        v.setLlegadaNombre(llegada);
        return v;
    }

    @Test
    void tuMesResumeLosViajesDelMesPedido() {
        rd10.setCodigo("RD-10");
        Ruta i18 = linea(18L, "I-18");
        conHistorialDesde(
                hacia(rd10, LocalDateTime.of(2026, 10, 30, 8, 0), 5, "UTP"),   // octubre
                hacia(rd10, LocalDateTime.of(2026, 10, 31, 8, 0), 5, "UTP"),   // octubre
                hacia(rd10, LocalDateTime.of(2026, 11, 2, 7, 0), 5, "UTP"),
                hacia(rd10, LocalDateTime.of(2026, 11, 2, 18, 0), 1, "Casa"),
                hacia(i18, LocalDateTime.of(2026, 11, 3, 7, 0), 4, "UTP"),
                hacia(rd10, LocalDateTime.of(2026, 11, 30, 23, 50), 0, "Casa"),
                hacia(rd10, LocalDateTime.of(2026, 12, 1, 7, 0), 5, "UTP"));  // diciembre

        var mes = service.miMes(7L, "2026-11");

        assertThat(mes.mes()).isEqualTo("2026-11");
        assertThat(mes.viajes()).isEqualTo(4);
        assertThat(mes.minutosABordo()).isEqualTo(80);
        assertThat(mes.dias()).isEqualTo(3);
        assertThat(mes.lineas()).isEqualTo(2);
        assertThat(mes.lineaFavorita()).isEqualTo("RD-10");
        assertThat(mes.destinoFavorito()).isEqualTo("UTP");
        assertThat(mes.viajesCompartidos()).isEqualTo(2);
        assertThat(mes.puntos()).isEqualTo(20);
        assertThat(mes.viajesMesAnterior()).isEqualTo(2);
        verify(viajeRepository).findByUsuarioIdUsuarioAndInicioGreaterThanEqualOrderByInicioAsc(
                7L, LocalDateTime.of(2026, 10, 1, 0, 0));
    }

    @Test
    void sinMesEsElMesActualDeLima() {
        conHistorialDesde();

        var mes = service.miMes(7L, null);

        assertThat(mes.mes()).isEqualTo("2026-12");
        assertThat(mes.viajes()).isZero();
        assertThat(mes.lineaFavorita()).isNull();
        assertThat(mes.destinoFavorito()).isNull();
    }

    @Test
    void unMesMalEscritoOFuturoEs400() {
        assertThatThrownBy(() -> service.miMes(7L, "noviembre"))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessage("El mes va como 2026-11");
        assertThatThrownBy(() -> service.miMes(7L, "2027-01"))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessage("Ese mes todavía no llega");
    }
}

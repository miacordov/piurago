package com.piuragopiura.piuragopiura_backend.service.impl;

import com.piuragopiura.piuragopiura_backend.dto.CrearViajeCompartidoDTO;
import com.piuragopiura.piuragopiura_backend.dto.PosicionCompartidaDTO;
import com.piuragopiura.piuragopiura_backend.exception.RecursoNoEncontradoException;
import com.piuragopiura.piuragopiura_backend.exception.SoloRegistradosException;
import com.piuragopiura.piuragopiura_backend.model.Ruta;
import com.piuragopiura.piuragopiura_backend.model.UsuarioAnonimo;
import com.piuragopiura.piuragopiura_backend.model.UsuarioRegistrado;
import com.piuragopiura.piuragopiura_backend.model.ViajeCompartido;
import com.piuragopiura.piuragopiura_backend.repository.RutaRepository;
import com.piuragopiura.piuragopiura_backend.repository.UsuarioRepository;
import com.piuragopiura.piuragopiura_backend.repository.ViajeCompartidoRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.mockito.junit.jupiter.MockitoSettings;
import org.mockito.quality.Strictness;

import java.math.BigDecimal;
import java.security.SecureRandom;
import java.time.Clock;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.util.List;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
@MockitoSettings(strictness = Strictness.LENIENT)
class ViajeCompartidoServiceImplTest {

    private static final ZoneId LIMA = ZoneId.of("America/Lima");
    private static final LocalDateTime AHORA = LocalDateTime.of(2026, 12, 1, 7, 30);

    @Mock private ViajeCompartidoRepository repository;
    @Mock private UsuarioRepository usuarioRepository;
    @Mock private RutaRepository rutaRepository;

    private ViajeCompartidoServiceImpl service;
    private UsuarioRegistrado carla;
    private UsuarioRegistrado diego;
    private Ruta rd10;

    @BeforeEach
    void setUp() {
        service = new ViajeCompartidoServiceImpl(repository, usuarioRepository, rutaRepository,
                Clock.fixed(AHORA.atZone(LIMA).toInstant(), LIMA), new SecureRandom());
        carla = new UsuarioRegistrado();
        carla.setIdUsuario(7L);
        diego = new UsuarioRegistrado();
        diego.setIdUsuario(9L);
        rd10 = new Ruta();
        rd10.setIdRuta(10L);
        rd10.setCodigo("RD-10");
        rd10.setNombre("Grau - Castilla");
        when(usuarioRepository.findById(7L)).thenReturn(Optional.of(carla));
        when(rutaRepository.findById(10L)).thenReturn(Optional.of(rd10));
        when(repository.save(any(ViajeCompartido.class))).thenAnswer(i -> i.getArgument(0));
        when(repository.findByUsuarioIdUsuarioAndTerminadoEnIsNull(7L)).thenReturn(List.of());
    }

    private ViajeCompartido compartido(UsuarioRegistrado de, String token) {
        ViajeCompartido v = new ViajeCompartido();
        v.setToken(token);
        v.setUsuario(de);
        v.setRuta(rd10);
        v.setDestinoNombre("UTP");
        v.setCreadoEn(AHORA.minusMinutes(10));
        v.setVenceEn(AHORA.plusHours(2));
        when(repository.findByToken(token)).thenReturn(Optional.of(v));
        return v;
    }

    private static PosicionCompartidaDTO posicion(String lat, String lon) {
        return new PosicionCompartidaDTO(new BigDecimal(lat), new BigDecimal(lon), "A_BORDO", 3);
    }

    // ---------- crear ----------

    @Test
    void creaUnEnlaceConTokenAleatorioQueVenceEnTresHoras() {
        var creado = service.crear(7L, new CrearViajeCompartidoDTO("  UTP  ", 10L));

        assertThat(creado.token()).matches("[A-Za-z0-9_-]{43}");
        assertThat(creado.ruta()).isEqualTo("/v/" + creado.token());
        assertThat(creado.venceEn()).isEqualTo(AHORA.plusHours(3));
        var otro = service.crear(7L, new CrearViajeCompartidoDTO("UTP", null));
        assertThat(otro.token()).isNotEqualTo(creado.token());
    }

    @Test
    void guardaElDestinoRecortadoYLaLinea() {
        var captor = org.mockito.ArgumentCaptor.forClass(ViajeCompartido.class);

        service.crear(7L, new CrearViajeCompartidoDTO("  " + "x".repeat(100) + " ", 10L));

        verify(repository).save(captor.capture());
        ViajeCompartido v = captor.getValue();
        assertThat(v.getDestinoNombre()).hasSize(80);
        assertThat(v.getRuta()).isSameAs(rd10);
        assertThat(v.getUsuario()).isSameAs(carla);
        assertThat(v.getCreadoEn()).isEqualTo(AHORA);
        assertThat(v.getLatitud()).isNull();
    }

    @Test
    void alCrearOtroTerminaElQueTeniaAbiertoYBorraSuPosicion() {
        ViajeCompartido viejo = compartido(carla, "viejo");
        viejo.setLatitud(new BigDecimal("-5.19"));
        viejo.setLongitud(new BigDecimal("-80.63"));
        when(repository.findByUsuarioIdUsuarioAndTerminadoEnIsNull(7L)).thenReturn(List.of(viejo));

        service.crear(7L, new CrearViajeCompartidoDTO("UTP", 10L));

        assertThat(viejo.getTerminadoEn()).isEqualTo(AHORA);
        assertThat(viejo.getLatitud()).isNull();
        assertThat(viejo.getLongitud()).isNull();
    }

    @Test
    void elAnonimoNoComparte() {
        UsuarioAnonimo anonimo = new UsuarioAnonimo();
        anonimo.setIdUsuario(8L);
        when(usuarioRepository.findById(8L)).thenReturn(Optional.of(anonimo));

        assertThatThrownBy(() -> service.crear(8L, new CrearViajeCompartidoDTO("UTP", null)))
                .isInstanceOf(SoloRegistradosException.class);
        verify(repository, never()).save(any());
    }

    @Test
    void unaLineaQueNoExisteEs404() {
        assertThatThrownBy(() -> service.crear(7L, new CrearViajeCompartidoDTO("UTP", 99L)))
                .isInstanceOf(RecursoNoEncontradoException.class);
    }

    // ---------- posición ----------

    @Test
    void actualizaLaUltimaPosicion() {
        ViajeCompartido v = compartido(carla, "abc");

        service.actualizarPosicion(7L, "abc", posicion("-5.194490", "-80.632820"));

        assertThat(v.getLatitud()).isEqualByComparingTo("-5.194490");
        assertThat(v.getLongitud()).isEqualByComparingTo("-80.632820");
        assertThat(v.getPosicionEn()).isEqualTo(AHORA);
        assertThat(v.getEtapa()).isEqualTo("A_BORDO");
        assertThat(v.getParaderosRestantes()).isEqualTo(3);
    }

    @Test
    void soloLaDuenaActualizaSuViaje() {
        compartido(diego, "de-diego");

        assertThatThrownBy(() -> service.actualizarPosicion(7L, "de-diego", posicion("-5.19", "-80.63")))
                .isInstanceOf(RecursoNoEncontradoException.class);
        assertThatThrownBy(() -> service.actualizarPosicion(7L, "no-existe", posicion("-5.19", "-80.63")))
                .isInstanceOf(RecursoNoEncontradoException.class);
    }

    @Test
    void unViajeTerminadoOVencidoNoRecibePosiciones() {
        compartido(carla, "terminado").setTerminadoEn(AHORA.minusMinutes(1));
        compartido(carla, "vencido").setVenceEn(AHORA.minusMinutes(1));

        assertThatThrownBy(() -> service.actualizarPosicion(7L, "terminado", posicion("-5.19", "-80.63")))
                .isInstanceOf(RecursoNoEncontradoException.class)
                .hasMessage("Este viaje compartido ya terminó");
        assertThatThrownBy(() -> service.actualizarPosicion(7L, "vencido", posicion("-5.19", "-80.63")))
                .isInstanceOf(RecursoNoEncontradoException.class)
                .hasMessage("Este viaje compartido ya terminó");
    }

    @Test
    void validaLaPosicionYLaEtapa() {
        compartido(carla, "abc");

        assertThatThrownBy(() -> service.actualizarPosicion(7L, "abc", posicion("40.4", "-3.7")))
                .isInstanceOf(IllegalArgumentException.class);
        assertThatThrownBy(() -> service.actualizarPosicion(7L, "abc",
                new PosicionCompartidaDTO(new BigDecimal("-5.19"), new BigDecimal("-80.63"), "VOLANDO", null)))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessage("Etapa desconocida: VOLANDO");
        assertThatThrownBy(() -> service.actualizarPosicion(7L, "abc",
                new PosicionCompartidaDTO(new BigDecimal("-5.19"), new BigDecimal("-80.63"), null, -1)))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessage("Los paraderos restantes no pueden ser negativos");
    }

    // ---------- terminar ----------

    @Test
    void terminarBorraLaPosicion() {
        ViajeCompartido v = compartido(carla, "abc");
        service.actualizarPosicion(7L, "abc", posicion("-5.19", "-80.63"));

        service.terminar(7L, "abc");

        assertThat(v.getTerminadoEn()).isEqualTo(AHORA);
        assertThat(v.getLatitud()).isNull();
        assertThat(v.getLongitud()).isNull();
        assertThat(v.getPosicionEn()).isNull();
        assertThat(v.getEtapa()).isNull();
        assertThat(v.getParaderosRestantes()).isNull();
        // Terminar otra vez no falla ni cambia la hora.
        service.terminar(7L, "abc");
        assertThat(v.getTerminadoEn()).isEqualTo(AHORA);
    }

    @Test
    void nadieTerminaElViajeDeOtro() {
        ViajeCompartido v = compartido(diego, "de-diego");

        assertThatThrownBy(() -> service.terminar(7L, "de-diego"))
                .isInstanceOf(RecursoNoEncontradoException.class);
        assertThat(v.getTerminadoEn()).isNull();
    }

    // ---------- lo que ve el contacto ----------

    @Test
    void elContactoVeDestinoLineaYUltimaPosicion() {
        ViajeCompartido v = compartido(carla, "abc");
        service.actualizarPosicion(7L, "abc", posicion("-5.194490", "-80.632820"));

        var publico = service.verPublico("abc");

        assertThat(publico.estado()).isEqualTo("EN_CAMINO");
        assertThat(publico.destinoNombre()).isEqualTo("UTP");
        assertThat(publico.linea()).isEqualTo("RD-10");
        assertThat(publico.latitud()).isEqualByComparingTo("-5.194490");
        assertThat(publico.actualizadoEn()).isEqualTo(AHORA);
        assertThat(publico.etapa()).isEqualTo("A_BORDO");
        assertThat(publico.paraderosRestantes()).isEqualTo(3);
        v.setRuta(null);
        assertThat(service.verPublico("abc").linea()).isNull();
    }

    @Test
    void terminadoOVencidoNoMuestraLaPosicion() {
        ViajeCompartido terminado = compartido(carla, "terminado");
        terminado.setTerminadoEn(AHORA.minusMinutes(1));
        ViajeCompartido vencido = compartido(carla, "vencido");
        vencido.setVenceEn(AHORA.minusMinutes(1));
        vencido.setLatitud(new BigDecimal("-5.19"));
        vencido.setLongitud(new BigDecimal("-80.63"));
        vencido.setPosicionEn(AHORA.minusMinutes(2));

        assertThat(service.verPublico("terminado").estado()).isEqualTo("TERMINADO");
        var v = service.verPublico("vencido");
        assertThat(v.estado()).isEqualTo("VENCIDO");
        assertThat(v.latitud()).isNull();
        assertThat(v.longitud()).isNull();
        assertThat(v.actualizadoEn()).isNull();
        assertThat(v.destinoNombre()).isEqualTo("UTP");
    }

    @Test
    void unTokenQueNoExisteEs404() {
        assertThatThrownBy(() -> service.verPublico("no-existe"))
                .isInstanceOf(RecursoNoEncontradoException.class);
    }

    @Test
    void cierraLosVencidosQueNadieTerminoYBorraSuPosicion() {
        ViajeCompartido vencido = compartido(carla, "vencido");
        vencido.setVenceEn(AHORA.minusMinutes(5));
        vencido.setLatitud(new BigDecimal("-5.19"));
        vencido.setLongitud(new BigDecimal("-80.63"));
        vencido.setPosicionEn(AHORA.minusMinutes(6));
        vencido.setEtapa("A_BORDO");
        when(repository.findByTerminadoEnIsNullAndVenceEnBefore(AHORA)).thenReturn(List.of(vencido));

        assertThat(service.cerrarVencidos()).isEqualTo(1);

        assertThat(vencido.getTerminadoEn()).isEqualTo(AHORA);
        assertThat(vencido.getLatitud()).isNull();
        assertThat(vencido.getLongitud()).isNull();
        assertThat(vencido.getPosicionEn()).isNull();
        assertThat(vencido.getEtapa()).isNull();
        verify(repository).save(vencido);
    }
}

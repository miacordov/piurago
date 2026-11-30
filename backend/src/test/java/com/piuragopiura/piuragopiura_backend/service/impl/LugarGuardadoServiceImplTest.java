package com.piuragopiura.piuragopiura_backend.service.impl;

import com.piuragopiura.piuragopiura_backend.exception.RecursoNoEncontradoException;
import com.piuragopiura.piuragopiura_backend.exception.SoloRegistradosException;
import com.piuragopiura.piuragopiura_backend.model.LugarGuardado;
import com.piuragopiura.piuragopiura_backend.model.TipoLugarGuardado;
import com.piuragopiura.piuragopiura_backend.model.Usuario;
import com.piuragopiura.piuragopiura_backend.model.UsuarioAnonimo;
import com.piuragopiura.piuragopiura_backend.model.UsuarioRegistrado;
import com.piuragopiura.piuragopiura_backend.repository.LugarGuardadoRepository;
import com.piuragopiura.piuragopiura_backend.repository.UsuarioRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class LugarGuardadoServiceImplTest {

    private static final BigDecimal LAT = new BigDecimal("-5.194490");
    private static final BigDecimal LON = new BigDecimal("-80.632820");

    @Mock private LugarGuardadoRepository lugarGuardadoRepository;
    @Mock private UsuarioRepository usuarioRepository;

    private LugarGuardadoServiceImpl service;
    private UsuarioRegistrado carla;

    @BeforeEach
    void setUp() {
        service = new LugarGuardadoServiceImpl(lugarGuardadoRepository, usuarioRepository);
        carla = new UsuarioRegistrado();
        carla.setIdUsuario(7L);
    }

    private LugarGuardado lugar(long id, String nombre, TipoLugarGuardado tipo, int minuto) {
        LugarGuardado l = new LugarGuardado();
        l.setIdLugarGuardado(id);
        l.setUsuario(carla);
        l.setNombre(nombre);
        l.setTipo(tipo);
        l.setLatitud(LAT);
        l.setLongitud(LON);
        l.setFechaCreacion(LocalDateTime.of(2026, 11, 1, 8, minuto));
        return l;
    }

    private void conLugares(LugarGuardado... lugares) {
        when(usuarioRepository.findById(7L)).thenReturn(Optional.of(carla));
        when(lugarGuardadoRepository.findByUsuarioIdUsuarioOrderByFechaCreacionAsc(7L))
                .thenReturn(new ArrayList<>(List.of(lugares)));
        when(lugarGuardadoRepository.save(any())).thenAnswer(i -> i.getArgument(0));
    }

    @Test
    void guardaUnLugarConElNombreRecortado() {
        conLugares();

        LugarGuardado guardado = service.guardar(7L, "  Casa de mi tía  ", TipoLugarGuardado.OTRO, LAT, LON);

        assertThat(guardado.getUsuario()).isSameAs(carla);
        assertThat(guardado.getNombre()).isEqualTo("Casa de mi tía");
        assertThat(guardado.getTipo()).isEqualTo(TipoLugarGuardado.OTRO);
        assertThat(guardado.getLatitud()).isEqualTo(LAT);
        assertThat(guardado.getLongitud()).isEqualTo(LON);
        verify(lugarGuardadoRepository).save(guardado);
    }

    @Test
    void unaSegundaCasaReemplazaALaAnterior() {
        LugarGuardado casa = lugar(5L, "Casa", TipoLugarGuardado.CASA, 0);
        conLugares(casa);
        BigDecimal otraLat = new BigDecimal("-5.180000");

        LugarGuardado guardado = service.guardar(7L, "Casa nueva", TipoLugarGuardado.CASA, otraLat, LON);

        assertThat(guardado.getIdLugarGuardado()).isEqualTo(5L);
        assertThat(guardado.getNombre()).isEqualTo("Casa nueva");
        assertThat(guardado.getLatitud()).isEqualTo(otraLat);
    }

    @Test
    void elMismoNombreSinImportarMayusculasReemplaza() {
        LugarGuardado gimnasio = lugar(9L, "Gimnasio", TipoLugarGuardado.OTRO, 0);
        conLugares(gimnasio);

        LugarGuardado guardado = service.guardar(7L, "gimnasio", TipoLugarGuardado.OTRO, LAT, LON);

        assertThat(guardado.getIdLugarGuardado()).isEqualTo(9L);
        assertThat(guardado.getNombre()).isEqualTo("gimnasio");
    }

    @Test
    void noGuardaMasDeVeinteLugaresPeroSiReemplaza() {
        LugarGuardado[] veinte = new LugarGuardado[LugarGuardadoServiceImpl.MAX_LUGARES];
        for (int i = 0; i < veinte.length; i++) {
            veinte[i] = lugar(i + 1, "Lugar " + i, TipoLugarGuardado.OTRO, i);
        }
        conLugares(veinte);

        assertThatThrownBy(() -> service.guardar(7L, "Uno más", TipoLugarGuardado.OTRO, LAT, LON))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessage("Puedes guardar hasta 20 lugares. Borra uno para agregar otro.");
        assertThat(service.guardar(7L, "Lugar 3", TipoLugarGuardado.OTRO, LAT, LON).getIdLugarGuardado())
                .isEqualTo(4L);
    }

    @Test
    void pideUnNombreDeHastaCuarentaCaracteres() {
        assertThatThrownBy(() -> service.guardar(7L, "   ", TipoLugarGuardado.OTRO, LAT, LON))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessage("Ponle un nombre al lugar");
        assertThatThrownBy(() -> service.guardar(7L, "x".repeat(41), TipoLugarGuardado.OTRO, LAT, LON))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessage("El nombre admite hasta 40 caracteres");
        verify(lugarGuardadoRepository, never()).save(any());
    }

    @Test
    void rechazaUnLugarFueraDelPeru() {
        assertThatThrownBy(() -> service.guardar(7L, "Madrid", TipoLugarGuardado.OTRO,
                new BigDecimal("40.4"), new BigDecimal("-3.7")))
                .isInstanceOf(IllegalArgumentException.class);
        verify(lugarGuardadoRepository, never()).save(any());
    }

    @Test
    void elAnonimoNoGuardaEnLaCuenta() {
        Usuario anonimo = new UsuarioAnonimo();
        anonimo.setIdUsuario(8L);
        when(usuarioRepository.findById(8L)).thenReturn(Optional.of(anonimo));

        assertThatThrownBy(() -> service.guardar(8L, "Casa", TipoLugarGuardado.CASA, LAT, LON))
                .isInstanceOf(SoloRegistradosException.class);
        verify(lugarGuardadoRepository, never()).save(any());
    }

    @Test
    void listaCasaEstudioYTrabajoPrimero() {
        when(lugarGuardadoRepository.findByUsuarioIdUsuarioOrderByFechaCreacionAsc(7L)).thenReturn(List.of(
                lugar(1L, "Gimnasio", TipoLugarGuardado.OTRO, 0),
                lugar(2L, "Trabajo", TipoLugarGuardado.TRABAJO, 1),
                lugar(3L, "Paradero Grau", TipoLugarGuardado.PARADERO, 2),
                lugar(4L, "Casa", TipoLugarGuardado.CASA, 3),
                lugar(5L, "UTP", TipoLugarGuardado.ESTUDIO, 4)));

        assertThat(service.listar(7L)).extracting(LugarGuardado::getNombre)
                .containsExactly("Casa", "UTP", "Trabajo", "Gimnasio", "Paradero Grau");
    }

    @Test
    void soloBorraLosLugaresPropios() {
        LugarGuardado casa = lugar(5L, "Casa", TipoLugarGuardado.CASA, 0);
        when(lugarGuardadoRepository.findByIdLugarGuardadoAndUsuarioIdUsuario(5L, 7L)).thenReturn(Optional.of(casa));
        when(lugarGuardadoRepository.findByIdLugarGuardadoAndUsuarioIdUsuario(6L, 7L)).thenReturn(Optional.empty());

        service.borrar(7L, 5L);
        verify(lugarGuardadoRepository).delete(casa);

        assertThatThrownBy(() -> service.borrar(7L, 6L)).isInstanceOf(RecursoNoEncontradoException.class);
    }
}

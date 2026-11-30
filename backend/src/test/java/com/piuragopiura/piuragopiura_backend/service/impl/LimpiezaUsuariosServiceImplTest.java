package com.piuragopiura.piuragopiura_backend.service.impl;

import com.piuragopiura.piuragopiura_backend.repository.UsuarioRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.Clock;
import java.time.LocalDateTime;
import java.time.ZoneId;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class LimpiezaUsuariosServiceImplTest {

    private static final ZoneId ZONA_LIMA = ZoneId.of("America/Lima");
    private static final LocalDateTime AHORA = LocalDateTime.of(2026, 11, 4, 3, 45);
    private static final Clock RELOJ = Clock.fixed(AHORA.atZone(ZONA_LIMA).toInstant(), ZONA_LIMA);

    @Mock private UsuarioRepository usuarioRepository;

    @Test
    void borraLosAnonimosInactivosDeMasDeTreintaDiasPorDefecto() {
        LimpiezaUsuariosServiceImpl service = new LimpiezaUsuariosServiceImpl(usuarioRepository, 30, RELOJ);
        when(usuarioRepository.borrarAnonimosInactivos(AHORA.minusDays(30))).thenReturn(5);

        int borrados = service.borrarAnonimosInactivos();

        assertThat(borrados).isEqualTo(5);
        verify(usuarioRepository).borrarAnonimosInactivos(AHORA.minusDays(30));
    }

    @Test
    void elPlazoSeConfigura() {
        LimpiezaUsuariosServiceImpl service = new LimpiezaUsuariosServiceImpl(usuarioRepository, 60, RELOJ);
        when(usuarioRepository.borrarAnonimosInactivos(AHORA.minusDays(60))).thenReturn(0);

        assertThat(service.borrarAnonimosInactivos()).isZero();
        assertThat(service.getInactividadDias()).isEqualTo(60);
    }

    @Test
    void noAceptaUnPlazoMenorQueUnDia() {
        assertThatThrownBy(() -> new LimpiezaUsuariosServiceImpl(usuarioRepository, 0, RELOJ))
                .isInstanceOf(IllegalArgumentException.class);
    }
}

package com.piuragopiura.piuragopiura_backend.tarea;

import com.piuragopiura.piuragopiura_backend.service.ViajeCompartidoService;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.scheduling.annotation.Scheduled;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatCode;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class CierreViajesCompartidosProgramadoTest {

    @Mock private ViajeCompartidoService service;

    @Test
    void cierraLosVencidos() {
        when(service.cerrarVencidos()).thenReturn(2);

        new CierreViajesCompartidosProgramado(service).cerrarVencidos();

        verify(service).cerrarVencidos();
    }

    @Test
    void unFalloNoDetieneLasSiguientesEjecuciones() {
        when(service.cerrarVencidos()).thenThrow(new IllegalStateException("base caída"));

        assertThatCode(() -> new CierreViajesCompartidosProgramado(service).cerrarVencidos())
                .doesNotThrowAnyException();
    }

    @Test
    void correCadaDiezMinutos() throws NoSuchMethodException {
        Scheduled programacion = CierreViajesCompartidosProgramado.class
                .getMethod("cerrarVencidos").getAnnotation(Scheduled.class);

        assertThat(programacion).isNotNull();
        assertThat(programacion.fixedDelayString()).isEqualTo("${piurago.viaje-compartido.cierre-ms:600000}");
    }
}

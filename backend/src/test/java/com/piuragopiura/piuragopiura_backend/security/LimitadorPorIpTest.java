package com.piuragopiura.piuragopiura_backend.security;

import org.junit.jupiter.api.Test;

import java.util.concurrent.atomic.AtomicLong;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * Limitador por IP con ventana fija. Reloj inyectado para que las pruebas sean
 * deterministas (no dependen del tiempo real).
 */
class LimitadorPorIpTest {

    private final AtomicLong ahora = new AtomicLong(1_000_000L);

    private LimitadorPorIp limitador(int max, long ventanaMs) {
        return new LimitadorPorIp(max, ventanaMs, ahora::get);
    }

    @Test
    void permiteHastaElMaximoYRechazaElSiguienteEnLaMismaVentana() {
        LimitadorPorIp limitador = limitador(3, 60_000L);

        assertThat(limitador.evaluar("1.1.1.1").permitido()).isTrue();
        assertThat(limitador.evaluar("1.1.1.1").permitido()).isTrue();
        assertThat(limitador.evaluar("1.1.1.1").permitido()).isTrue();

        LimitadorPorIp.Resultado cuarto = limitador.evaluar("1.1.1.1");
        assertThat(cuarto.permitido()).isFalse();
        assertThat(cuarto.retryAfterSegundos()).isPositive();
    }

    @Test
    void alAvanzarLaVentanaVuelveAPermitir() {
        LimitadorPorIp limitador = limitador(1, 60_000L);

        assertThat(limitador.evaluar("2.2.2.2").permitido()).isTrue();
        assertThat(limitador.evaluar("2.2.2.2").permitido()).isFalse();

        ahora.addAndGet(60_001L); // pasó la ventana
        assertThat(limitador.evaluar("2.2.2.2").permitido()).isTrue();
    }

    @Test
    void ipsDistintasCuentanPorSeparado() {
        LimitadorPorIp limitador = limitador(1, 60_000L);

        assertThat(limitador.evaluar("3.3.3.3").permitido()).isTrue();
        assertThat(limitador.evaluar("4.4.4.4").permitido()).isTrue();
    }
}

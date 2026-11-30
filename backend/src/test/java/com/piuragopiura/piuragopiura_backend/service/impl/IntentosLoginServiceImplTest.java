package com.piuragopiura.piuragopiura_backend.service.impl;

import com.google.common.base.Ticker;
import com.piuragopiura.piuragopiura_backend.exception.LimiteFrecuenciaException;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.time.Duration;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatCode;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

/**
 * Bloqueo de una cuenta tras varios logins fallidos (OWASP API2: autenticación
 * rota). Complementa el límite por IP de LimiteIpFilter: un atacante que reparte
 * los intentos entre muchas IP igual queda frenado en la cuenta atacada.
 */
class IntentosLoginServiceImplTest {

    /** Reloj manual para avanzar el tiempo en la prueba. */
    static final class RelojManual extends Ticker {
        private long nanos;

        void avanzar(Duration d) {
            nanos += d.toNanos();
        }

        @Override
        public long read() {
            return nanos;
        }
    }

    private RelojManual reloj;
    private IntentosLoginServiceImpl intentos;

    @BeforeEach
    void setUp() {
        reloj = new RelojManual();
        intentos = new IntentosLoginServiceImpl(5, 15, reloj); // 5 fallos, bloqueo de 15 min
    }

    private void fallar(String email, int veces) {
        for (int i = 0; i < veces; i++) {
            intentos.registrarFallo(email);
        }
    }

    @Test
    @DisplayName("tras 5 logins fallidos la cuenta queda bloqueada y dice cuándo reintentar")
    void bloqueaTrasCincoFallos() {
        fallar("ana@piurago.pe", 4);
        assertThatCode(() -> intentos.verificar("ana@piurago.pe")).doesNotThrowAnyException();

        fallar("ana@piurago.pe", 1);
        assertThatThrownBy(() -> intentos.verificar(" ANA@piurago.pe "))
                .isInstanceOf(LimiteFrecuenciaException.class)
                .satisfies(e -> assertThat(((LimiteFrecuenciaException) e).getRetryAfterSegundos())
                        .isEqualTo(15 * 60));
    }

    @Test
    @DisplayName("el bloqueo de una cuenta no afecta a otras")
    void otraCuentaNoSeBloquea() {
        fallar("ana@piurago.pe", 5);
        assertThatCode(() -> intentos.verificar("otro@piurago.pe")).doesNotThrowAnyException();
    }

    @Test
    @DisplayName("el bloqueo se levanta al terminar la ventana de 15 minutos")
    void seDesbloqueaTrasLaVentana() {
        fallar("ana@piurago.pe", 5);
        reloj.avanzar(Duration.ofMinutes(15).plusSeconds(1));
        assertThatCode(() -> intentos.verificar("ana@piurago.pe")).doesNotThrowAnyException();
    }

    @Test
    @DisplayName("un login correcto borra los fallos acumulados")
    void loginCorrectoLimpiaLosFallos() {
        fallar("ana@piurago.pe", 4);
        intentos.registrarExito("ana@piurago.pe");
        fallar("ana@piurago.pe", 4);
        assertThatCode(() -> intentos.verificar("ana@piurago.pe")).doesNotThrowAnyException();
    }

    @Test
    @DisplayName("un correo vacío o nulo no rompe el servicio")
    void correoNulo() {
        intentos.registrarFallo(null);
        assertThatCode(() -> intentos.verificar(null)).doesNotThrowAnyException();
    }
}

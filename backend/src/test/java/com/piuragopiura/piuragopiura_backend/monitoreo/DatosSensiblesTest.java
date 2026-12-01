package com.piuragopiura.piuragopiura_backend.monitoreo;

import org.junit.jupiter.api.Test;

import static org.assertj.core.api.Assertions.assertThat;

/** Los logs no guardan el correo completo de nadie (RNF-08). */
class DatosSensiblesTest {

    @Test
    void enmascaraElCorreoDejandoLaPrimeraLetraYElDominio() {
        assertThat(DatosSensibles.enmascararCorreo("ana.perez@gmail.com")).isEqualTo("a***@gmail.com");
    }

    @Test
    void unTextoQueNoEsCorreoNoSeMuestra() {
        assertThat(DatosSensibles.enmascararCorreo("sin-arroba")).isEqualTo("***");
        assertThat(DatosSensibles.enmascararCorreo("@dominio.com")).isEqualTo("***");
        assertThat(DatosSensibles.enmascararCorreo(null)).isEqualTo("***");
    }
}

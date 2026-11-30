package com.piuragopiura.piuragopiura_backend.exception;

import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import org.slf4j.MDC;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;

import java.util.Map;

import static org.assertj.core.api.Assertions.assertThat;

class GlobalExceptionHandlerTest {

    private final GlobalExceptionHandler handler = new GlobalExceptionHandler();

    @AfterEach
    void limpiarMdc() {
        MDC.clear();
    }

    @Test
    void unErrorInesperadoDevuelve500SinDetallesInternosYConElRequestId() throws Exception {
        MDC.put("requestId", "abc-123");

        ResponseEntity<Map<String, String>> r =
                handler.handleInesperado(new IllegalStateException("tabla secreta rota"));

        assertThat(r.getStatusCode()).isEqualTo(HttpStatus.INTERNAL_SERVER_ERROR);
        assertThat(r.getBody()).containsEntry("error", "Error interno del servidor");
        assertThat(r.getBody()).containsEntry("requestId", "abc-123");
        assertThat(r.getBody().toString()).doesNotContain("tabla secreta");
    }
}

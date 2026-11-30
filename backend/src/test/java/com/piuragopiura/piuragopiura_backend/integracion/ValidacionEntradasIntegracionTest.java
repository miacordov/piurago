package com.piuragopiura.piuragopiura_backend.integracion;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.MediaType;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * Hallazgo del escaneo de OWASP ZAP sobre la versión integrada: un carácter nulo
 * (U+0000) en el deviceUuid llegaba hasta PostgreSQL, que lo rechaza ("invalid byte
 * sequence for encoding UTF8: 0x00"), y la API respondía 500. Las entradas con
 * caracteres de control deben rechazarse con 400 antes de tocar la base.
 */
@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class ValidacionEntradasIntegracionTest {

    @Autowired private MockMvc mvc;

    private void anonimo(String json, int estadoEsperado) throws Exception {
        mvc.perform(post("/api/usuarios/anonimo").contentType(MediaType.APPLICATION_JSON).content(json))
                .andExpect(status().is(estadoEsperado));
    }

    @Test
    @DisplayName("un deviceUuid con caracteres de control responde 400, no 500")
    void deviceUuidConCaracterNulo() throws Exception {
        anonimo("{\"deviceUuid\":\"abc\\u0000def\"}", 400);
        anonimo("{\"deviceUuid\":\"abc\\ndef\"}", 400);
        anonimo("{\"deviceUuid\":\"John Doe AND 1=1 -- \"}", 400);
    }

    @Test
    @DisplayName("un tipoDispositivo con caracteres de control responde 400")
    void tipoDispositivoConCaracterNulo() throws Exception {
        anonimo("{\"deviceUuid\":\"dispositivo-valido-123\",\"tipoDispositivo\":\"AND\\u0000ROID\"}", 400);
    }

    @Test
    @DisplayName("los identificadores que usa la app siguen siendo válidos")
    void formatosValidos() throws Exception {
        anonimo("{\"deviceUuid\":\"piurago-dev-0123456789abcdef0123456789abcdef\",\"tipoDispositivo\":\"ANDROID\"}", 200);
        anonimo("{\"deviceUuid\":\"piurago-dev-1764371234567-004213\",\"tipoDispositivo\":\"WEB\"}", 200);
        anonimo("{\"deviceUuid\":\"3f2b8c1e-9a4d-4b6f-8e21-7c5d9a0b1e2f\"}", 200);
    }

    @Test
    @DisplayName("un nombre con caracteres de control en el registro responde 400")
    void nombreConCaracterNulo() throws Exception {
        mvc.perform(post("/api/auth/registro").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"nombre\":\"Ana\\u0000\",\"email\":\"nulo@piurago.pe\",\"password\":\"clave-segura-123\"}"))
                .andExpect(status().isBadRequest());
    }
}

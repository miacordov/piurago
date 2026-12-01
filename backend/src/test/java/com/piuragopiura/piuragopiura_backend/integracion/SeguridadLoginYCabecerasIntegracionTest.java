package com.piuragopiura.piuragopiura_backend.integracion;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.MediaType;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;

import java.util.UUID;

import static org.hamcrest.Matchers.containsString;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * Bloqueo de cuenta por logins fallidos (429 con Retry-After) y cabeceras de
 * seguridad HTTP, con la configuración real de Spring Security.
 */
@SpringBootTest(properties = "piurago.seguridad.login-max-fallos=3")
@AutoConfigureMockMvc
@ActiveProfiles("test")
class SeguridadLoginYCabecerasIntegracionTest {

    @Autowired private MockMvc mvc;

    private static String login(String email, String password) {
        return "{\"email\":\"" + email + "\",\"password\":\"" + password + "\"}";
    }

    @Test
    @DisplayName("tras 3 logins fallidos la cuenta responde 429, aunque luego la contraseña sea correcta")
    void bloqueaLaFuerzaBrutaSobreUnaCuenta() throws Exception {
        String email = "fb-" + UUID.randomUUID() + "@piurago.pe";
        mvc.perform(post("/api/auth/registro")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"nombre\":\"Ana\",\"email\":\"" + email + "\",\"password\":\"clave-segura-123\"}"))
                .andExpect(status().isOk());

        for (int i = 0; i < 3; i++) {
            mvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON)
                            .content(login(email, "adivinando-" + i)))
                    .andExpect(status().isUnauthorized());
        }

        mvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON)
                        .content(login(email, "clave-segura-123")))
                .andExpect(status().isTooManyRequests())
                .andExpect(header().string("Retry-After", "900"))
                .andExpect(jsonPath("$.error").value(containsString("Demasiados intentos")));
    }

    @Test
    @DisplayName("todas las respuestas llevan las cabeceras de seguridad")
    void cabecerasDeSeguridad() throws Exception {
        mvc.perform(get("/api/rutas"))
                .andExpect(header().string("X-Content-Type-Options", "nosniff"))
                .andExpect(header().string("X-Frame-Options", "DENY"))
                .andExpect(header().string("Content-Security-Policy", containsString("frame-ancestors 'none'")))
                .andExpect(header().string("Referrer-Policy", "no-referrer"))
                .andExpect(header().string("Permissions-Policy", containsString("geolocation=()")))
                .andExpect(header().string("Cache-Control", containsString("no-store")))
                // Observación de OWASP ZAP (regla 90004).
                .andExpect(header().string("Cross-Origin-Resource-Policy", "same-origin"));
    }
}

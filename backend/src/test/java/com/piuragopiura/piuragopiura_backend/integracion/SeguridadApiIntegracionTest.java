package com.piuragopiura.piuragopiura_backend.integracion;

import com.jayway.jsonpath.JsonPath;
import com.piuragopiura.piuragopiura_backend.model.Ruta;
import com.piuragopiura.piuragopiura_backend.repository.RutaRepository;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.MediaType;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;

import java.util.UUID;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * Pruebas de seguridad de la API con la configuración real (Spring Security +
 * JWT + validaciones), sobre H2. Cubren autenticación, autorización por rol y
 * validación de entradas (OWASP API Top 10: API1, API2, API5 y API8).
 */
@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class SeguridadApiIntegracionTest {

    @Autowired private MockMvc mvc;
    @Autowired private RutaRepository rutaRepository;

    private String tokenAnonimo() throws Exception {
        String cuerpo = mvc.perform(post("/api/usuarios/anonimo")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"deviceUuid\":\"" + UUID.randomUUID() + "\"}"))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        return JsonPath.read(cuerpo, "$.token");
    }

    private Long rutaId() {
        Ruta ruta = new Ruta();
        ruta.setCodigo("S-" + UUID.randomUUID().toString().substring(0, 6));
        ruta.setNombre("Ruta seguridad");
        ruta.setActiva(true);
        return rutaRepository.save(ruta).getIdRuta();
    }

    @Test
    @DisplayName("sin token la API responde 401")
    void sinToken() throws Exception {
        mvc.perform(get("/api/rutas")).andExpect(status().isUnauthorized());
        mvc.perform(post("/api/reportes-gps")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"idRuta\":1,\"latitud\":-5.19,\"longitud\":-80.63}"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    @DisplayName("un token alterado o inventado no da acceso")
    void tokenInvalido() throws Exception {
        String token = tokenAnonimo();
        String alterado = token.substring(0, token.length() - 4) + "abcd";
        mvc.perform(get("/api/rutas").header("Authorization", "Bearer " + alterado))
                .andExpect(status().isUnauthorized());
        mvc.perform(get("/api/rutas").header("Authorization", "Bearer no.es.un.jwt"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    @DisplayName("un pasajero anónimo no puede lanzar el recálculo de congestión")
    void recalculoSoloRegistrados() throws Exception {
        mvc.perform(post("/api/historico-congestion/recalcular-todas")
                        .header("Authorization", "Bearer " + tokenAnonimo()))
                .andExpect(status().isForbidden());
    }

    @Test
    @DisplayName("rechaza coordenadas fuera del Perú y reportes incompletos")
    void validaReporteGps() throws Exception {
        String token = tokenAnonimo();
        Long idRuta = rutaId();

        mvc.perform(post("/api/reportes-gps")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"idRuta\":" + idRuta + ",\"latitud\":40.4,\"longitud\":-3.7}"))
                .andExpect(status().isBadRequest());

        mvc.perform(post("/api/reportes-gps")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"latitud\":-5.19,\"longitud\":-80.63}"))
                .andExpect(status().isBadRequest());
    }

    @Test
    @DisplayName("el registro valida correo y largo de la contraseña")
    void validaRegistro() throws Exception {
        mvc.perform(post("/api/auth/registro")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"nombre\":\"Ana\",\"email\":\"no-es-correo\",\"password\":\"clave-segura-123\"}"))
                .andExpect(status().isBadRequest());
        mvc.perform(post("/api/auth/registro")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"nombre\":\"Ana\",\"email\":\"ana@piurago.pe\",\"password\":\"corta\"}"))
                .andExpect(status().isBadRequest());
    }

    @Test
    @DisplayName("health es público y responde solo el estado")
    void healthPublico() throws Exception {
        mvc.perform(get("/actuator/health"))
                .andExpect(status().isOk())
                .andExpect(org.springframework.test.web.servlet.result.MockMvcResultMatchers
                        .jsonPath("$.components").doesNotExist());
    }
}

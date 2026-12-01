package com.piuragopiura.piuragopiura_backend.integracion;

import com.jayway.jsonpath.JsonPath;
import com.piuragopiura.piuragopiura_backend.model.Paradero;
import com.piuragopiura.piuragopiura_backend.model.Ruta;
import com.piuragopiura.piuragopiura_backend.repository.ParaderoRepository;
import com.piuragopiura.piuragopiura_backend.repository.RutaRepository;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.MediaType;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;

import java.math.BigDecimal;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * Monitoreo (sección 12 del informe): requestId por petición, logs con niveles
 * y sin datos sensibles, métricas propias de PiuraGo y acceso a /actuator
 * protegido con el token de monitoreo.
 */
@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
@ExtendWith(OutputCaptureExtension.class)
class MonitoreoIntegracionTest {

    /** Igual al de application-test.properties (solo para pruebas). */
    private static final String TOKEN_MONITOREO = "token-monitoreo-solo-pruebas-0123456789";

    @Autowired private MockMvc mvc;
    @Autowired private RutaRepository rutaRepository;
    @Autowired private ParaderoRepository paraderoRepository;

    private String tokenAnonimo() throws Exception {
        String cuerpo = mvc.perform(post("/api/usuarios/anonimo")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"deviceUuid\":\"" + UUID.randomUUID() + "\"}"))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        return JsonPath.read(cuerpo, "$.token");
    }

    private Long rutaConParadero() {
        Ruta ruta = new Ruta();
        ruta.setCodigo("M-" + UUID.randomUUID().toString().substring(0, 6));
        ruta.setNombre("Ruta monitoreo");
        ruta.setActiva(true);
        ruta = rutaRepository.save(ruta);
        Paradero p = new Paradero();
        p.setRuta(ruta);
        p.setNombre("Plaza");
        p.setLatitud(new BigDecimal("-5.194500"));
        p.setLongitud(new BigDecimal("-80.632800"));
        p.setOrdenSecuencial((short) 1);
        paraderoRepository.save(p);
        return ruta.getIdRuta();
    }

    private String prometheus() throws Exception {
        return mvc.perform(get("/actuator/prometheus")
                        .header("Authorization", "Bearer " + TOKEN_MONITOREO))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
    }

    @Test
    @DisplayName("cada respuesta lleva un X-Request-Id y se registra en el log")
    void requestIdYLogDePeticion(CapturedOutput salida) throws Exception {
        String id = mvc.perform(get("/api/rutas"))
                .andExpect(status().isUnauthorized())
                .andExpect(header().exists("X-Request-Id"))
                .andReturn().getResponse().getHeader("X-Request-Id");

        assertThat(id).matches("[A-Za-z0-9-]{8,64}");
        assertThat(salida.getOut()).contains("HTTP GET /api/rutas -> 401");
        assertThat(salida.getOut()).contains(id);
    }

    @Test
    @DisplayName("respeta un X-Request-Id válido y reemplaza uno malicioso")
    void requestIdDelCliente() throws Exception {
        mvc.perform(get("/actuator/health").header("X-Request-Id", "app-movil-1234"))
                .andExpect(header().string("X-Request-Id", "app-movil-1234"));

        String reemplazado = mvc.perform(get("/actuator/health")
                        .header("X-Request-Id", "x\nFALSO ERROR inyectado"))
                .andReturn().getResponse().getHeader("X-Request-Id");
        assertThat(reemplazado).doesNotContain("FALSO").matches("[A-Za-z0-9-]{8,64}");
    }

    @Test
    @DisplayName("las métricas piden el token de monitoreo")
    void metricasProtegidas() throws Exception {
        mvc.perform(get("/actuator/metrics")).andExpect(status().isUnauthorized());
        mvc.perform(get("/actuator/metrics").header("Authorization", "Bearer " + tokenAnonimo()))
                .andExpect(status().isForbidden());
        mvc.perform(get("/actuator/metrics").header("Authorization", "Bearer token-equivocado-0000000000"))
                .andExpect(status().isUnauthorized());
        mvc.perform(get("/actuator/metrics").header("Authorization", "Bearer " + TOKEN_MONITOREO))
                .andExpect(status().isOk());
    }

    @Test
    @DisplayName("cuenta reportes GPS, consultas de ETA por origen y colaboradores activos")
    void metricasDePiuraGo(CapturedOutput salida) throws Exception {
        String token = tokenAnonimo();
        Long idRuta = rutaConParadero();

        mvc.perform(get("/api/reportes-gps/eta/{id}", idRuta).header("Authorization", "Bearer " + token))
                .andExpect(status().isOk());
        mvc.perform(post("/api/reportes-gps")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"idRuta\":" + idRuta + ",\"latitud\":-5.194611,\"longitud\":-80.632522}"))
                .andExpect(status().isOk());

        String metricas = prometheus();
        assertThat(metricas).contains("piurago_reportes_gps_total");
        assertThat(metricas).contains("piurago_eta_consultas_total{origen=\"SIMULADO\"");
        assertThat(metricas).containsPattern("piurago_colaboradores_activos(\\{[^}]*\\})? [1-9]");
        assertThat(metricas).contains("http_server_requests_seconds");

        // RNF-08: el log no guarda las coordenadas del colaborador.
        assertThat(salida.getOut()).doesNotContain("-5.194611").doesNotContain("-80.632522");
    }

    @Test
    @DisplayName("un login fallido se cuenta y se registra sin el correo completo ni la contraseña")
    void loginFallido(CapturedOutput salida) throws Exception {
        mvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"email\":\"intruso.prueba@gmail.com\",\"password\":\"clave-adivinada-1\"}"))
                .andExpect(status().isUnauthorized());

        assertThat(salida.getOut()).contains("WARN").contains("Login fallido").contains("i***@gmail.com");
        assertThat(salida.getOut()).doesNotContain("intruso.prueba@gmail.com").doesNotContain("clave-adivinada-1");
        assertThat(prometheus()).contains("piurago_auth_login_total{resultado=\"fallido\"");
    }

    @Test
    @DisplayName("un JSON mal formado sigue respondiendo 400, no 500")
    void jsonMalFormado() throws Exception {
        mvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{esto no es json"))
                .andExpect(status().isBadRequest());
    }
}

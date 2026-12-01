package com.piuragopiura.piuragopiura_backend.integracion;

import com.jayway.jsonpath.JsonPath;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.HttpMethod;
import org.springframework.http.MediaType;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

import java.util.List;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.request;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * Matriz de permisos de los endpoints que llegaron de main (Mis lugares,
 * historial de viajes, Comparto mi viaje, Excel de congestión) con la
 * configuración de seguridad v2: ninguna regla nueva queda tapada por otra y
 * cada uno responde según quién llama (sin token, anónimo o registrado).
 */
@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class PermisosTrasFusionIntegracionTest {

    @Autowired private MockMvc mvc;

    /** Endpoints solo para cuentas registradas. */
    private static final List<Object[]> SOLO_REGISTRADOS = List.of(
            new Object[] {HttpMethod.GET, "/api/lugares-guardados"},
            new Object[] {HttpMethod.POST, "/api/lugares-guardados"},
            new Object[] {HttpMethod.DELETE, "/api/lugares-guardados/1"},
            new Object[] {HttpMethod.POST, "/api/viajes"},
            new Object[] {HttpMethod.GET, "/api/viajes/mi-trayecto"},
            new Object[] {HttpMethod.GET, "/api/viajes/mi-mes"},
            new Object[] {HttpMethod.GET, "/api/viajes/aporte"},
            new Object[] {HttpMethod.DELETE, "/api/viajes"},
            new Object[] {HttpMethod.POST, "/api/viajes-compartidos"},
            new Object[] {HttpMethod.PUT, "/api/viajes-compartidos/abc/posicion"},
            new Object[] {HttpMethod.DELETE, "/api/viajes-compartidos/abc"},
            new Object[] {HttpMethod.GET, "/api/historico-congestion/exportar"});

    private static final String TOKEN_COMPARTIDO = "abcdefghijklmnopqrstuvwxyz012345";

    private String tokenAnonimo() throws Exception {
        String cuerpo = mvc.perform(post("/api/usuarios/anonimo")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"deviceUuid\":\"" + UUID.randomUUID() + "\"}"))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        return JsonPath.read(cuerpo, "$.token");
    }

    private String tokenRegistrado() throws Exception {
        String email = "permisos-" + UUID.randomUUID() + "@piurago.pe";
        String cuerpo = mvc.perform(post("/api/auth/registro")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"nombre\":\"Ana\",\"email\":\"" + email
                                + "\",\"password\":\"clave-segura-123\"}"))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        return JsonPath.read(cuerpo, "$.token");
    }

    private int estado(HttpMethod metodo, String ruta, String token) throws Exception {
        MockHttpServletRequestBuilder pedido = request(metodo, ruta)
                .contentType(MediaType.APPLICATION_JSON)
                .content("{}");
        if (token != null) pedido.header("Authorization", "Bearer " + token);
        return mvc.perform(pedido).andReturn().getResponse().getStatus();
    }

    @Test
    @DisplayName("sin token, los endpoints de cuentas registradas responden 401")
    void sinTokenResponde401() throws Exception {
        for (Object[] e : SOLO_REGISTRADOS) {
            assertThat(estado((HttpMethod) e[0], (String) e[1], null))
                    .as("%s %s", e[0], e[1]).isEqualTo(401);
        }
    }

    @Test
    @DisplayName("el pasajero anónimo recibe 403 en los endpoints de cuentas registradas")
    void anonimoRecibe403() throws Exception {
        String token = tokenAnonimo();
        for (Object[] e : SOLO_REGISTRADOS) {
            assertThat(estado((HttpMethod) e[0], (String) e[1], token))
                    .as("%s %s", e[0], e[1]).isEqualTo(403);
        }
    }

    @Test
    @DisplayName("la cuenta registrada pasa la seguridad en todos ellos")
    void registradoPasaLaSeguridad() throws Exception {
        String token = tokenRegistrado();
        for (Object[] e : SOLO_REGISTRADOS) {
            assertThat(estado((HttpMethod) e[0], (String) e[1], token))
                    .as("%s %s", e[0], e[1]).isNotIn(401, 403);
        }
    }

    @Test
    @DisplayName("el enlace de Comparto mi viaje se abre sin cuenta")
    void viajeCompartidoPublicoSinCuenta() throws Exception {
        assertThat(estado(HttpMethod.GET, "/v/" + TOKEN_COMPARTIDO, null)).isEqualTo(200);
        // Token con formato válido pero que no existe: 404, no 401.
        assertThat(estado(HttpMethod.GET, "/api/publico/viajes-compartidos/" + TOKEN_COMPARTIDO, null))
                .isEqualTo(404);
    }

    @Test
    @DisplayName("lo público de Comparto mi viaje es solo lectura")
    void viajeCompartidoPublicoSoloLectura() throws Exception {
        assertThat(estado(HttpMethod.POST, "/api/publico/viajes-compartidos/" + TOKEN_COMPARTIDO, null))
                .isEqualTo(401);
        assertThat(estado(HttpMethod.DELETE, "/v/" + TOKEN_COMPARTIDO, null)).isEqualTo(401);
    }

    @Test
    @DisplayName("las métricas siguen cerradas sin el token de monitoreo, aunque haya sesión")
    void metricasCerradas() throws Exception {
        assertThat(estado(HttpMethod.GET, "/actuator/metrics", null)).isIn(401, 403);
        assertThat(estado(HttpMethod.GET, "/actuator/metrics", tokenRegistrado())).isEqualTo(403);
    }
}

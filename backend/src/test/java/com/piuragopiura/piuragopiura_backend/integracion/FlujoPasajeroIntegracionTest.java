package com.piuragopiura.piuragopiura_backend.integracion;

import com.jayway.jsonpath.JsonPath;
import com.piuragopiura.piuragopiura_backend.model.Paradero;
import com.piuragopiura.piuragopiura_backend.model.Ruta;
import com.piuragopiura.piuragopiura_backend.repository.ParaderoRepository;
import com.piuragopiura.piuragopiura_backend.repository.RutaRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.MediaType;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

import java.math.BigDecimal;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * Prueba de integración de punta a punta: controller → service → repository →
 * base de datos (H2 en modo PostgreSQL, perfil "test"), con Spring Security y
 * JWT reales. Recorre el flujo principal del pasajero:
 * registro/login o anónimo → rutas y paraderos → reporte GPS → ETA REAL →
 * posiciones anónimas.
 */
@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class FlujoPasajeroIntegracionTest {

    @Autowired private MockMvc mvc;
    @Autowired private RutaRepository rutaRepository;
    @Autowired private ParaderoRepository paraderoRepository;

    private Ruta ruta;

    @BeforeEach
    void crearRutaConParaderos() {
        ruta = new Ruta();
        ruta.setCodigo("T-" + UUID.randomUUID().toString().substring(0, 6));
        ruta.setNombre("Ruta de prueba");
        ruta.setActiva(true);
        ruta.setFrecuenciaMinutos(10);
        ruta = rutaRepository.save(ruta);
        paradero("Plaza de Armas", "-5.194500", "-80.632800", 1);
        paradero("Av. Grau", "-5.196000", "-80.629000", 2);
        paradero("Open Plaza", "-5.180000", "-80.620000", 3);
    }

    private void paradero(String nombre, String lat, String lon, int orden) {
        Paradero p = new Paradero();
        p.setRuta(ruta);
        p.setNombre(nombre);
        p.setLatitud(new BigDecimal(lat));
        p.setLongitud(new BigDecimal(lon));
        p.setOrdenSecuencial((short) orden);
        paraderoRepository.save(p);
    }

    private String registrar(String email) throws Exception {
        MvcResult r = mvc.perform(post("/api/auth/registro")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"nombre":"Ana","email":"%s","password":"clave-segura-123"}
                                """.formatted(email)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.token").isNotEmpty())
                .andExpect(jsonPath("$.nombre").value("Ana"))
                .andReturn();
        return JsonPath.read(r.getResponse().getContentAsString(), "$.token");
    }

    private String anonimo() throws Exception {
        MvcResult r = mvc.perform(post("/api/usuarios/anonimo")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"deviceUuid":"%s","tipoDispositivo":"ANDROID"}
                                """.formatted(UUID.randomUUID())))
                .andExpect(status().isOk())
                .andReturn();
        return JsonPath.read(r.getResponse().getContentAsString(), "$.token");
    }

    private void reportarGps(String token, String lat, String lon) throws Exception {
        mvc.perform(post("/api/reportes-gps")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"idRuta":%d,"latitud":%s,"longitud":%s}
                                """.formatted(ruta.getIdRuta(), lat, lon)))
                .andExpect(status().isOk());
    }

    @Test
    @DisplayName("registro, login correcto y login con contraseña incorrecta")
    void registroYLogin() throws Exception {
        String email = "ana-" + UUID.randomUUID() + "@piurago.pe";
        registrar(email);

        mvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"email":"%s","password":"clave-segura-123"}
                                """.formatted(email)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.token").isNotEmpty())
                // El nombre con el que se registró, para saludar en Inicio.
                .andExpect(jsonPath("$.nombre").value("Ana"))
                .andExpect(jsonPath("$.email").value(email));

        mvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"email":"%s","password":"otra-clave-999"}
                                """.formatted(email)))
                .andExpect(status().isUnauthorized());
    }

    @Test
    @DisplayName("el mismo correo no se puede registrar dos veces")
    void registroDuplicado() throws Exception {
        String email = "dup-" + UUID.randomUUID() + "@piurago.pe";
        registrar(email);
        mvc.perform(post("/api/auth/registro")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"nombre":"Ana","email":"%s","password":"clave-segura-123"}
                                """.formatted(email)))
                .andExpect(status().isBadRequest());
    }

    @Test
    @DisplayName("un pasajero anónimo consulta rutas y paraderos en orden")
    void anonimoConsultaRutasYParaderos() throws Exception {
        String token = anonimo();

        mvc.perform(get("/api/rutas").header("Authorization", "Bearer " + token))
                .andExpect(status().isOk());

        mvc.perform(get("/api/rutas/{id}/paraderos", ruta.getIdRuta())
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(3))
                .andExpect(jsonPath("$[0].nombre").value("Plaza de Armas"))
                .andExpect(jsonPath("$[2].nombre").value("Open Plaza"));
    }

    @Test
    @DisplayName("sin colaboradores el ETA es SIMULADO y la cobertura es cero")
    void sinColaboradores() throws Exception {
        String token = anonimo();

        mvc.perform(get("/api/reportes-gps/eta/{id}", ruta.getIdRuta())
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.origen").value("SIMULADO"));

        mvc.perform(get("/api/rutas/{id}/posiciones", ruta.getIdRuta())
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.colaboradoresActivos").value(0))
                .andExpect(jsonPath("$.posiciones.length()").value(0));
    }

    @Test
    @DisplayName("con reportes GPS de un colaborador el ETA es REAL y la posición es anónima")
    void conColaborador() throws Exception {
        String email = "colab-" + UUID.randomUUID() + "@piurago.pe";
        String colaborador = registrar(email);
        reportarGps(colaborador, "-5.194600", "-80.632500");
        reportarGps(colaborador, "-5.195200", "-80.631000");

        String consultante = anonimo();
        mvc.perform(get("/api/reportes-gps/eta/{id}", ruta.getIdRuta())
                        .header("Authorization", "Bearer " + consultante))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.origen").value("REAL"))
                .andExpect(jsonPath("$.minutosEstimados").isNumber());

        MvcResult r = mvc.perform(get("/api/rutas/{id}/posiciones", ruta.getIdRuta())
                        .header("Authorization", "Bearer " + consultante))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.colaboradoresActivos").value(1))
                .andExpect(jsonPath("$.posiciones[0].latitud").value(-5.1952))
                .andReturn();

        // RNF-08: otros pasajeros no ven quién es el colaborador.
        String cuerpo = r.getResponse().getContentAsString();
        assertThat(cuerpo).doesNotContain(email, "idUsuario", "email", "deviceUuid", "nombre");
    }
}

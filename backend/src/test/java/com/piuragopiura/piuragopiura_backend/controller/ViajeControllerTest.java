package com.piuragopiura.piuragopiura_backend.controller;

import com.piuragopiura.piuragopiura_backend.dto.ViajeRequestDTO;
import com.piuragopiura.piuragopiura_backend.model.Viaje;
import com.piuragopiura.piuragopiura_backend.security.JwtAuthFilter;
import com.piuragopiura.piuragopiura_backend.security.JwtUtil;
import com.piuragopiura.piuragopiura_backend.security.LimiteIpFilter;
import com.piuragopiura.piuragopiura_backend.security.LimitadorPorIp;
import com.piuragopiura.piuragopiura_backend.security.SecurityConfig;
import com.piuragopiura.piuragopiura_backend.security.UsuarioAutenticado;
import com.piuragopiura.piuragopiura_backend.service.ViajeService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.time.LocalDateTime;
import java.util.List;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(ViajeController.class)
@Import({SecurityConfig.class, JwtAuthFilter.class, LimiteIpFilter.class, LimitadorPorIp.class})
@TestPropertySource(properties = "app.cors.allowed-origin-patterns=http://localhost:*")
class ViajeControllerTest {

    private static final String ANONIMO = "token-anonimo";
    private static final String REGISTRADO = "token-registrado";

    @Autowired private MockMvc mvc;

    @MockitoBean private ViajeService viajeService;
    @MockitoBean private com.piuragopiura.piuragopiura_backend.service.MiTrayectoService miTrayectoService;
    @MockitoBean private JwtUtil jwtUtil;
    @MockitoBean private UserDetailsService userDetailsService;

    @BeforeEach
    void tokens() {
        when(jwtUtil.esValido(ANONIMO)).thenReturn(true);
        when(jwtUtil.extraerEmail(ANONIMO)).thenReturn("anon:dispositivo-1");
        when(userDetailsService.loadUserByUsername("anon:dispositivo-1")).thenReturn(new UsuarioAutenticado(
                "anon:dispositivo-1", "", List.of(new SimpleGrantedAuthority("ROLE_ANONIMO")), 8L));
        when(jwtUtil.esValido(REGISTRADO)).thenReturn(true);
        when(jwtUtil.extraerEmail(REGISTRADO)).thenReturn("carla@correo.com");
        when(userDetailsService.loadUserByUsername("carla@correo.com")).thenReturn(new UsuarioAutenticado(
                "carla@correo.com", "", List.of(new SimpleGrantedAuthority("ROLE_REGISTRADO")), 7L));
    }

    private static final String CUERPO = """
            {"idRuta": 10, "idParaderoSubida": 101, "idParaderoBajada": 102,
             "partidaNombre": "Casa", "partidaLatitud": -5.1945, "partidaLongitud": -80.6328,
             "llegadaNombre": "UTP", "llegadaLatitud": -5.1789, "llegadaLongitud": -80.6543,
             "minutos": 25}""";

    @Test
    void elAnonimoNoRegistraViajes() throws Exception {
        mvc.perform(post("/api/viajes").header("Authorization", "Bearer " + ANONIMO)
                        .contentType(MediaType.APPLICATION_JSON).content(CUERPO))
                .andExpect(status().isForbidden());
        mvc.perform(delete("/api/viajes").header("Authorization", "Bearer " + ANONIMO))
                .andExpect(status().isForbidden());
        verifyNoInteractions(viajeService);
    }

    @Test
    void registrarRespondeCreadoYSiCompartioGps() throws Exception {
        Viaje v = new Viaje();
        v.setIdViaje(3L);
        v.setInicio(LocalDateTime.of(2026, 12, 1, 7, 15));
        v.setFin(LocalDateTime.of(2026, 12, 1, 7, 40));
        v.setReportesGps(14);
        when(viajeService.registrar(eq(7L), any(ViajeRequestDTO.class))).thenReturn(v);

        mvc.perform(post("/api/viajes").header("Authorization", "Bearer " + REGISTRADO)
                        .contentType(MediaType.APPLICATION_JSON).content(CUERPO))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.idViaje").value(3))
                .andExpect(jsonPath("$.compartioGps").value(true));
    }

    @Test
    void sinMinutosResponde400() throws Exception {
        mvc.perform(post("/api/viajes").header("Authorization", "Bearer " + REGISTRADO)
                        .contentType(MediaType.APPLICATION_JSON).content("{\"idRuta\": 10}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.minutos").value("Indica cuántos minutos duró"));
        verifyNoInteractions(viajeService);
    }

    @Test
    void borrarMiHistorialDiceCuantosBorro() throws Exception {
        when(viajeService.borrarHistorial(7L)).thenReturn(12);

        mvc.perform(delete("/api/viajes").header("Authorization", "Bearer " + REGISTRADO))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.borrados").value(12));
    }

    @Test
    void miAporteEsDelRegistrado() throws Exception {
        when(viajeService.aporte(7L)).thenReturn(new com.piuragopiura.piuragopiura_backend.dto.AporteDTO(20, 3, 2,
                List.of(new com.piuragopiura.piuragopiura_backend.dto.AporteDTO.Insignia(
                        "PRIMER_APORTE", "Primer aporte", "Comparte tu primer viaje", true, 1, 1))));

        mvc.perform(get("/api/viajes/aporte").header("Authorization", "Bearer " + REGISTRADO))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.puntos").value(20))
                .andExpect(jsonPath("$.insignias[0].codigo").value("PRIMER_APORTE"))
                .andExpect(jsonPath("$.insignias[0].obtenida").value(true));
        mvc.perform(get("/api/viajes/aporte").header("Authorization", "Bearer " + ANONIMO))
                .andExpect(status().isForbidden());
    }

    @Test
    void miTrayectoDevuelveElHabitualOSinContenido() throws Exception {
        var dto = new com.piuragopiura.piuragopiura_backend.dto.MiTrayectoDTO(
                "Casa", new java.math.BigDecimal("-5.194"), new java.math.BigDecimal("-80.633"),
                "UTP", new java.math.BigDecimal("-5.179"), new java.math.BigDecimal("-80.654"),
                4, java.time.LocalTime.of(7, 15), java.time.LocalTime.of(7, 10), 18L,
                "Sal a las 7:10", List.of());
        when(miTrayectoService.deAhora(7L)).thenReturn(java.util.Optional.of(dto));

        mvc.perform(get("/api/viajes/mi-trayecto").header("Authorization", "Bearer " + REGISTRADO))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.llegadaNombre").value("UTP"))
                .andExpect(jsonPath("$.horaHabitual").value("07:15:00"))
                .andExpect(jsonPath("$.salidaSugerida").value("07:10:00"))
                .andExpect(jsonPath("$.idRutaRecomendada").value(18));

        when(miTrayectoService.deAhora(7L)).thenReturn(java.util.Optional.empty());
        mvc.perform(get("/api/viajes/mi-trayecto").header("Authorization", "Bearer " + REGISTRADO))
                .andExpect(status().isNoContent());
        mvc.perform(get("/api/viajes/mi-trayecto").header("Authorization", "Bearer " + ANONIMO))
                .andExpect(status().isForbidden());
    }

    @Test
    void tuMesEsDelRegistrado() throws Exception {
        when(viajeService.miMes(7L, "2026-11")).thenReturn(new com.piuragopiura.piuragopiura_backend.dto.MiMesDTO(
                "2026-11", 4, 80, 3, 2, "RD-10", "UTP", 2, 20, 2));

        mvc.perform(get("/api/viajes/mi-mes").param("mes", "2026-11").header("Authorization", "Bearer " + REGISTRADO))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.viajes").value(4))
                .andExpect(jsonPath("$.minutosABordo").value(80))
                .andExpect(jsonPath("$.lineaFavorita").value("RD-10"));
        mvc.perform(get("/api/viajes/mi-mes").header("Authorization", "Bearer " + ANONIMO))
                .andExpect(status().isForbidden());
    }
}

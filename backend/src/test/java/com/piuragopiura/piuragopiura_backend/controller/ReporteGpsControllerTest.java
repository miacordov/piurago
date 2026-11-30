package com.piuragopiura.piuragopiura_backend.controller;

import com.piuragopiura.piuragopiura_backend.exception.LimiteFrecuenciaException;
import com.piuragopiura.piuragopiura_backend.exception.ReporteImplausibleException;
import com.piuragopiura.piuragopiura_backend.monitoreo.MetricasPiuraGo;
import com.piuragopiura.piuragopiura_backend.security.JwtAuthFilter;
import com.piuragopiura.piuragopiura_backend.security.JwtUtil;
import com.piuragopiura.piuragopiura_backend.security.LimiteIpFilter;
import com.piuragopiura.piuragopiura_backend.security.LimitadorPorIp;
import com.piuragopiura.piuragopiura_backend.security.SecurityConfig;
import com.piuragopiura.piuragopiura_backend.security.UsuarioAutenticado;
import com.piuragopiura.piuragopiura_backend.service.EtaService;
import com.piuragopiura.piuragopiura_backend.service.ReporteGpsService;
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

import java.math.BigDecimal;
import java.util.List;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * POST /api/reportes-gps con la seguridad real (SecurityConfig, JwtAuthFilter).
 * El servicio está mockeado: aquí se prueba que las excepciones de protección se
 * traducen a 429 (con Retry-After) y 422.
 */
@WebMvcTest(ReporteGpsController.class)
@Import({SecurityConfig.class, JwtAuthFilter.class,
        LimiteIpFilter.class, LimitadorPorIp.class})
@TestPropertySource(properties = "app.cors.allowed-origin-patterns=http://localhost:*")
class ReporteGpsControllerTest {

    private static final String TOKEN = "token-de-prueba";
    private static final String CUERPO = "{\"idRuta\":2,\"latitud\":-5.19,\"longitud\":-80.63}";

    @Autowired private MockMvc mvc;

    @MockitoBean private ReporteGpsService reporteGpsService;
    @MockitoBean private EtaService etaService;
    // Métricas del monitoreo (el controlador cuenta reportes y consultas de ETA).
    @MockitoBean private MetricasPiuraGo metricas;
    @MockitoBean private JwtUtil jwtUtil;
    @MockitoBean private UserDetailsService userDetailsService;

    @BeforeEach
    void tokenValido() {
        when(jwtUtil.esValido(TOKEN)).thenReturn(true);
        when(jwtUtil.extraerEmail(TOKEN)).thenReturn("anon:dispositivo-1");
        when(userDetailsService.loadUserByUsername("anon:dispositivo-1")).thenReturn(
                new UsuarioAutenticado("anon:dispositivo-1", "",
                        List.of(new SimpleGrantedAuthority("ROLE_ANONIMO")), 1L));
    }

    @Test
    void sinTokenResponde401() throws Exception {
        mvc.perform(post("/api/reportes-gps").contentType(MediaType.APPLICATION_JSON).content(CUERPO))
                .andExpect(status().isUnauthorized());

        verifyNoInteractions(reporteGpsService);
    }

    @Test
    void demasiadosReportesResponde429ConRetryAfter() throws Exception {
        when(reporteGpsService.registrarReporte(eq(1L), eq(2L), any(BigDecimal.class), any(BigDecimal.class)))
                .thenThrow(new LimiteFrecuenciaException("Demasiados reportes: esperá 2 s.", 2));

        mvc.perform(post("/api/reportes-gps")
                        .header("Authorization", "Bearer " + TOKEN)
                        .contentType(MediaType.APPLICATION_JSON).content(CUERPO))
                .andExpect(status().isTooManyRequests())
                .andExpect(header().string("Retry-After", "2"))
                .andExpect(jsonPath("$.error").exists());
    }

    @Test
    void reporteImplausibleResponde422() throws Exception {
        when(reporteGpsService.registrarReporte(eq(1L), eq(2L), any(BigDecimal.class), any(BigDecimal.class)))
                .thenThrow(new ReporteImplausibleException("El punto está a 1500 m del recorrido de la línea."));

        mvc.perform(post("/api/reportes-gps")
                        .header("Authorization", "Bearer " + TOKEN)
                        .contentType(MediaType.APPLICATION_JSON).content(CUERPO))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.error").value("El punto está a 1500 m del recorrido de la línea."));
    }
}

package com.piuragopiura.piuragopiura_backend.controller;

import com.piuragopiura.piuragopiura_backend.dto.VelocidadesCongestionDTO;
import com.piuragopiura.piuragopiura_backend.security.JwtAuthFilter;
import com.piuragopiura.piuragopiura_backend.security.JwtUtil;
import com.piuragopiura.piuragopiura_backend.security.LimiteIpFilter;
import com.piuragopiura.piuragopiura_backend.security.LimitadorPorIp;
import com.piuragopiura.piuragopiura_backend.security.SecurityConfig;
import com.piuragopiura.piuragopiura_backend.service.ExportacionCongestionService;
import com.piuragopiura.piuragopiura_backend.service.HistoricoCongestionService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.security.core.userdetails.User;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.math.BigDecimal;
import java.util.List;

import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(HistoricoCongestionController.class)
@Import({SecurityConfig.class, JwtAuthFilter.class, LimiteIpFilter.class, LimitadorPorIp.class})
@TestPropertySource(properties = "app.cors.allowed-origin-patterns=http://localhost:*")
class HistoricoCongestionControllerVelocidadesTest {

    private static final String TOKEN = "token-de-prueba";

    @Autowired private MockMvc mvc;

    @MockitoBean private HistoricoCongestionService historicoCongestionService;
    @MockitoBean private ExportacionCongestionService exportacionCongestionService;
    @MockitoBean private JwtUtil jwtUtil;
    @MockitoBean private UserDetailsService userDetailsService;

    @BeforeEach
    void tokenValido() {
        when(jwtUtil.esValido(TOKEN)).thenReturn(true);
        when(jwtUtil.extraerEmail(TOKEN)).thenReturn("anon:dispositivo-1");
        when(userDetailsService.loadUserByUsername("anon:dispositivo-1"))
                .thenReturn(User.withUsername("anon:dispositivo-1").password("").roles("ANONIMO").build());
    }

    @Test
    void sinTokenResponde401() throws Exception {
        mvc.perform(get("/api/historico-congestion/velocidades")).andExpect(status().isUnauthorized());
        verifyNoInteractions(historicoCongestionService);
    }

    @Test
    void devuelveLasVelocidadesDeTodasLasLineasEnUnSoloPedido() throws Exception {
        when(historicoCongestionService.velocidades("TARDE_PICO", "VIE")).thenReturn(new VelocidadesCongestionDTO(
                "TARDE_PICO", "VIE", List.of(new VelocidadesCongestionDTO.Linea(1L, "RD-10",
                new BigDecimal("14.50"), "MEDIA", new BigDecimal("1.74"), 2,
                List.of(new VelocidadesCongestionDTO.Tramo(11L, 12L, "Grau", "Sánchez Cerro",
                        new BigDecimal("8.00"), "ALTA", new BigDecimal("5.10")))))));

        mvc.perform(get("/api/historico-congestion/velocidades")
                        .param("franjaHoraria", "TARDE_PICO").param("diaSemana", "VIE")
                        .header("Authorization", "Bearer " + TOKEN))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.franjaHoraria").value("TARDE_PICO"))
                .andExpect(jsonPath("$.diaSemana").value("VIE"))
                .andExpect(jsonPath("$.lineas[0].idRuta").value(1))
                .andExpect(jsonPath("$.lineas[0].codigoRuta").value("RD-10"))
                .andExpect(jsonPath("$.lineas[0].velocidadKmh").value(14.5))
                .andExpect(jsonPath("$.lineas[0].muestras").value(2))
                .andExpect(jsonPath("$.lineas[0].tramos[0].idParaderoDesde").value(11))
                .andExpect(jsonPath("$.lineas[0].tramos[0].idParaderoHasta").value(12))
                .andExpect(jsonPath("$.lineas[0].tramos[0].nivel").value("ALTA"));
    }

    @Test
    void sinParametrosDelegaConNulosParaQueElServicioUseLosDeAhora() throws Exception {
        when(historicoCongestionService.velocidades(null, null))
                .thenReturn(new VelocidadesCongestionDTO("NOCHE", "DOM", List.of()));

        mvc.perform(get("/api/historico-congestion/velocidades").header("Authorization", "Bearer " + TOKEN))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.lineas").isEmpty());
    }

    @Test
    void unaFranjaInvalidaResponde400() throws Exception {
        when(historicoCongestionService.velocidades("TARDE", null))
                .thenThrow(new IllegalArgumentException("franjaHoraria inválido: 'TARDE'"));

        mvc.perform(get("/api/historico-congestion/velocidades").param("franjaHoraria", "TARDE")
                        .header("Authorization", "Bearer " + TOKEN))
                .andExpect(status().isBadRequest());
    }
}

package com.piuragopiura.piuragopiura_backend.controller;

import com.piuragopiura.piuragopiura_backend.dto.ResumenCongestionDTO;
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

import java.util.List;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * Congestión "con adelanto": el anónimo ve la congestión de ahora; las otras
 * franjas y días, y el Excel, piden cuenta.
 */
@WebMvcTest(HistoricoCongestionController.class)
@Import({SecurityConfig.class, JwtAuthFilter.class, LimiteIpFilter.class, LimitadorPorIp.class})
@TestPropertySource(properties = "app.cors.allowed-origin-patterns=http://localhost:*")
class HistoricoCongestionControllerAdelantoTest {

    private static final String ANONIMO = "token-anonimo";
    private static final String REGISTRADO = "token-registrado";

    @Autowired private MockMvc mvc;

    @MockitoBean private HistoricoCongestionService historicoCongestionService;
    @MockitoBean private ExportacionCongestionService exportacionCongestionService;
    @MockitoBean private JwtUtil jwtUtil;
    @MockitoBean private UserDetailsService userDetailsService;

    @BeforeEach
    void tokens() {
        when(jwtUtil.esValido(ANONIMO)).thenReturn(true);
        when(jwtUtil.extraerEmail(ANONIMO)).thenReturn("anon:dispositivo-1");
        when(userDetailsService.loadUserByUsername("anon:dispositivo-1"))
                .thenReturn(User.withUsername("anon:dispositivo-1").password("").roles("ANONIMO").build());
        when(jwtUtil.esValido(REGISTRADO)).thenReturn(true);
        when(jwtUtil.extraerEmail(REGISTRADO)).thenReturn("carla@correo.com");
        when(userDetailsService.loadUserByUsername("carla@correo.com"))
                .thenReturn(User.withUsername("carla@correo.com").password("").roles("REGISTRADO").build());
    }

    private static ResumenCongestionDTO resumen(String franja, String dia) {
        return new ResumenCongestionDTO(franja, dia, null, null, null, 0, 0, List.of(), List.of(), 0, null);
    }

    @Test
    void elAnonimoVeLaCongestionDeAhora() throws Exception {
        when(historicoCongestionService.esDeAhora(null, null)).thenReturn(true);
        when(historicoCongestionService.resumenCiudad(null, null)).thenReturn(resumen("MANANA_PICO", "MAR"));

        mvc.perform(get("/api/historico-congestion/resumen").header("Authorization", "Bearer " + ANONIMO))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.franjaHoraria").value("MANANA_PICO"));
    }

    @Test
    void elAnonimoPuedePedirLaFranjaEnCurso() throws Exception {
        when(historicoCongestionService.esDeAhora("MANANA_PICO", null)).thenReturn(true);
        when(historicoCongestionService.resumenCiudad("MANANA_PICO", null)).thenReturn(resumen("MANANA_PICO", "MAR"));

        mvc.perform(get("/api/historico-congestion/resumen").param("franjaHoraria", "MANANA_PICO")
                        .header("Authorization", "Bearer " + ANONIMO))
                .andExpect(status().isOk());
    }

    @Test
    void otraFranjaPideCuentaAlAnonimo() throws Exception {
        when(historicoCongestionService.esDeAhora("TARDE_PICO", null)).thenReturn(false);

        mvc.perform(get("/api/historico-congestion/resumen").param("franjaHoraria", "TARDE_PICO")
                        .header("Authorization", "Bearer " + ANONIMO))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.error").value("Crea tu cuenta gratis para ver cómo estará más tarde"));
        verify(historicoCongestionService, never()).resumenCiudad(any(), any());
    }

    @Test
    void elRegistradoVeCualquierFranjaYDia() throws Exception {
        when(historicoCongestionService.resumenCiudad("TARDE_PICO", "VIE")).thenReturn(resumen("TARDE_PICO", "VIE"));

        mvc.perform(get("/api/historico-congestion/resumen").param("franjaHoraria", "TARDE_PICO")
                        .param("diaSemana", "VIE").header("Authorization", "Bearer " + REGISTRADO))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.franjaHoraria").value("TARDE_PICO"));
        verify(historicoCongestionService, never()).esDeAhora(any(), any());
    }

    @Test
    void elExcelEsSoloParaRegistrados() throws Exception {
        mvc.perform(get("/api/historico-congestion/exportar").header("Authorization", "Bearer " + ANONIMO))
                .andExpect(status().isForbidden());
        verifyNoInteractions(exportacionCongestionService);

        when(exportacionCongestionService.exportarExcel()).thenReturn(new byte[] {1, 2});
        mvc.perform(get("/api/historico-congestion/exportar").header("Authorization", "Bearer " + REGISTRADO))
                .andExpect(status().isOk());
    }
}

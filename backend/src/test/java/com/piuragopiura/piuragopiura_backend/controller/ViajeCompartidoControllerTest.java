package com.piuragopiura.piuragopiura_backend.controller;

import com.piuragopiura.piuragopiura_backend.dto.CrearViajeCompartidoDTO;
import com.piuragopiura.piuragopiura_backend.dto.PosicionCompartidaDTO;
import com.piuragopiura.piuragopiura_backend.dto.ViajeCompartidoCreadoDTO;
import com.piuragopiura.piuragopiura_backend.dto.ViajeCompartidoPublicoDTO;
import com.piuragopiura.piuragopiura_backend.exception.RecursoNoEncontradoException;
import com.piuragopiura.piuragopiura_backend.security.JwtAuthFilter;
import com.piuragopiura.piuragopiura_backend.security.JwtUtil;
import com.piuragopiura.piuragopiura_backend.security.LimiteIpFilter;
import com.piuragopiura.piuragopiura_backend.security.LimitadorPorIp;
import com.piuragopiura.piuragopiura_backend.security.SecurityConfig;
import com.piuragopiura.piuragopiura_backend.security.UsuarioAutenticado;
import com.piuragopiura.piuragopiura_backend.service.ViajeCompartidoService;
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
import java.time.LocalDateTime;
import java.util.List;

import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.not;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest({ViajeCompartidoController.class, ViajeCompartidoPublicoController.class})
@Import({SecurityConfig.class, JwtAuthFilter.class, LimiteIpFilter.class, LimitadorPorIp.class})
@TestPropertySource(properties = {
        "app.cors.allowed-origin-patterns=http://localhost:*",
        "piurago.seguridad.limite-ip-viaje-compartido-por-minuto=3"})
class ViajeCompartidoControllerTest {

    private static final String ANONIMO = "token-anonimo";
    private static final String REGISTRADO = "token-registrado";
    private static final String TOKEN = "Ab3_-Ab3_-Ab3_-Ab3_-Ab3_-Ab3_-Ab3_-Ab3_-Ab3";

    @Autowired private MockMvc mvc;

    @MockitoBean private ViajeCompartidoService service;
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

    @Test
    void elAnonimoNoComparteViajes() throws Exception {
        mvc.perform(post("/api/viajes-compartidos").header("Authorization", "Bearer " + ANONIMO)
                        .contentType(MediaType.APPLICATION_JSON).content("{\"destinoNombre\":\"UTP\"}"))
                .andExpect(status().isForbidden());
        mvc.perform(post("/api/viajes-compartidos")
                        .contentType(MediaType.APPLICATION_JSON).content("{\"destinoNombre\":\"UTP\"}"))
                .andExpect(status().isUnauthorized());
        verifyNoInteractions(service);
    }

    @Test
    void laRegistradaCreaActualizaYTermina() throws Exception {
        when(service.crear(eq(7L), any(CrearViajeCompartidoDTO.class)))
                .thenReturn(new ViajeCompartidoCreadoDTO(TOKEN, "/v/" + TOKEN, LocalDateTime.of(2026, 12, 1, 10, 30)));

        mvc.perform(post("/api/viajes-compartidos").header("Authorization", "Bearer " + REGISTRADO)
                        .contentType(MediaType.APPLICATION_JSON).content("{\"destinoNombre\":\"UTP\",\"idRuta\":10}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.token").value(TOKEN))
                .andExpect(jsonPath("$.ruta").value("/v/" + TOKEN));
        mvc.perform(put("/api/viajes-compartidos/" + TOKEN + "/posicion")
                        .header("Authorization", "Bearer " + REGISTRADO)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"latitud\":-5.19,\"longitud\":-80.63,\"etapa\":\"A_BORDO\",\"paraderosRestantes\":3}"))
                .andExpect(status().isNoContent());
        verify(service).actualizarPosicion(7L, TOKEN,
                new PosicionCompartidaDTO(new BigDecimal("-5.19"), new BigDecimal("-80.63"), "A_BORDO", 3));
        mvc.perform(delete("/api/viajes-compartidos/" + TOKEN).header("Authorization", "Bearer " + REGISTRADO))
                .andExpect(status().isNoContent());
        verify(service).terminar(7L, TOKEN);
    }

    @Test
    void sinDestinoEs400() throws Exception {
        mvc.perform(post("/api/viajes-compartidos").header("Authorization", "Bearer " + REGISTRADO)
                        .contentType(MediaType.APPLICATION_JSON).content("{\"destinoNombre\":\" \"}"))
                .andExpect(status().isBadRequest());
    }

    @Test
    void elContactoVeLosDatosSinCuentaYSinDatosPersonales() throws Exception {
        when(service.verPublico(TOKEN)).thenReturn(new ViajeCompartidoPublicoDTO("EN_CAMINO", "UTP", "RD-10",
                new BigDecimal("-5.194490"), new BigDecimal("-80.632820"), LocalDateTime.of(2026, 12, 1, 7, 30),
                "A_BORDO", 3));

        mvc.perform(get("/api/publico/viajes-compartidos/" + TOKEN))
                .andExpect(status().isOk())
                .andExpect(header().string("Cache-Control", containsString("no-store")))
                .andExpect(jsonPath("$.estado").value("EN_CAMINO"))
                .andExpect(jsonPath("$.linea").value("RD-10"))
                .andExpect(jsonPath("$.latitud").value(-5.19449))
                .andExpect(content().string(not(containsString("carla"))))
                .andExpect(content().string(not(containsString("usuario"))));
    }

    @Test
    void unTokenQueNoExisteEs404() throws Exception {
        when(service.verPublico("no-existe-00000000000000")).thenThrow(new RecursoNoEncontradoException("No existe"));

        mvc.perform(get("/api/publico/viajes-compartidos/no-existe-00000000000000"))
                .andExpect(status().isNotFound());
    }

    @Test
    void consultarDemasiadoDesdeUnaIpEs429() throws Exception {
        when(service.verPublico(TOKEN)).thenReturn(new ViajeCompartidoPublicoDTO("TERMINADO", "UTP", null,
                null, null, null, null, null));
        for (int i = 0; i < 3; i++) {
            mvc.perform(get("/api/publico/viajes-compartidos/" + TOKEN).with(r -> { r.setRemoteAddr("10.0.0.9"); return r; }))
                    .andExpect(status().isOk());
        }
        mvc.perform(get("/api/publico/viajes-compartidos/" + TOKEN).with(r -> { r.setRemoteAddr("10.0.0.9"); return r; }))
                .andExpect(status().isTooManyRequests())
                .andExpect(header().exists("Retry-After"));
        // Otra IP no se ve afectada.
        mvc.perform(get("/api/publico/viajes-compartidos/" + TOKEN).with(r -> { r.setRemoteAddr("10.0.0.10"); return r; }))
                .andExpect(status().isOk());
    }

    @Test
    void laPaginaDelEnlaceAbreSinCuentaYNoSeIndexa() throws Exception {
        mvc.perform(get("/v/" + TOKEN))
                .andExpect(status().isOk())
                .andExpect(content().contentTypeCompatibleWith(MediaType.TEXT_HTML))
                .andExpect(header().string("X-Robots-Tag", "noindex"))
                .andExpect(header().string("Referrer-Policy", "no-referrer"))
                .andExpect(content().string(containsString("PiuraGo")))
                .andExpect(content().string(containsString("/api/publico/viajes-compartidos/")));
        verifyNoInteractions(service);
    }

    @Test
    void unTokenConCaracteresRarosNiSeConsulta() throws Exception {
        mvc.perform(get("/v/<script>")).andExpect(status().isNotFound());
        mvc.perform(get("/api/publico/viajes-compartidos/abc")).andExpect(status().isNotFound());
        verifyNoInteractions(service);
    }

    @Test
    void lasRutasPublicasSoloAbrenLecturaDeUnSegmento() throws Exception {
        mvc.perform(put("/api/publico/viajes-compartidos/" + TOKEN)).andExpect(status().isUnauthorized());
        mvc.perform(delete("/api/publico/viajes-compartidos/" + TOKEN)).andExpect(status().isUnauthorized());
        mvc.perform(post("/v/" + TOKEN)).andExpect(status().isUnauthorized());
        mvc.perform(get("/v/" + TOKEN + "/otra")).andExpect(status().isUnauthorized());
        mvc.perform(get("/api/publico/viajes-compartidos/" + TOKEN + "/otra")).andExpect(status().isUnauthorized());
        verifyNoInteractions(service);
    }
}

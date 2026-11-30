package com.piuragopiura.piuragopiura_backend.security;

import com.piuragopiura.piuragopiura_backend.model.UsuarioAnonimo;
import com.piuragopiura.piuragopiura_backend.service.UsuarioService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.piuragopiura.piuragopiura_backend.controller.UsuarioController;

/**
 * Límite por IP en POST /api/usuarios/anonimo: tras el máximo por minuto, la IP
 * recibe 429. La seguridad real (SecurityConfig, filtros) está en juego.
 */
@WebMvcTest(UsuarioController.class)
@Import({SecurityConfig.class, JwtAuthFilter.class, LimiteIpFilter.class, LimitadorPorIp.class})
@TestPropertySource(properties = {
        "app.cors.allowed-origin-patterns=http://localhost:*",
        "piurago.seguridad.limite-ip-por-minuto=10"})
class LimiteIpFilterTest {

    private static final String CUERPO = "{\"deviceUuid\":\"dispositivo-1\",\"tipoDispositivo\":\"ANDROID\"}";

    @Autowired private MockMvc mvc;

    @MockitoBean private UsuarioService usuarioService;
    @MockitoBean private JwtUtil jwtUtil;
    @MockitoBean private UserDetailsService userDetailsService;

    @Test
    void demasiadosRegistrosDesdeLaMismaIpResponde429ConRetryAfter() throws Exception {
        UsuarioAnonimo anon = new UsuarioAnonimo();
        anon.setIdUsuario(1L);
        when(usuarioService.registrarAnonimo(any(), any())).thenReturn(anon);
        when(jwtUtil.generarTokenAnonimo(any(), any())).thenReturn("token");

        // Las primeras 10 pasan el filtro (no son 429).
        for (int i = 0; i < 10; i++) {
            mvc.perform(post("/api/usuarios/anonimo")
                            .contentType(MediaType.APPLICATION_JSON).content(CUERPO))
                    .andExpect(status().is(org.springframework.http.HttpStatus.OK.value()));
        }

        // La 11.ª desde la misma IP se corta con 429 y Retry-After.
        mvc.perform(post("/api/usuarios/anonimo")
                        .contentType(MediaType.APPLICATION_JSON).content(CUERPO))
                .andExpect(status().isTooManyRequests())
                .andExpect(header().exists("Retry-After"));
    }
}

package com.piuragopiura.piuragopiura_backend.controller;

import com.piuragopiura.piuragopiura_backend.model.LugarGuardado;
import com.piuragopiura.piuragopiura_backend.model.TipoLugarGuardado;
import com.piuragopiura.piuragopiura_backend.security.JwtAuthFilter;
import com.piuragopiura.piuragopiura_backend.security.JwtUtil;
import com.piuragopiura.piuragopiura_backend.security.LimiteIpFilter;
import com.piuragopiura.piuragopiura_backend.security.LimitadorPorIp;
import com.piuragopiura.piuragopiura_backend.security.SecurityConfig;
import com.piuragopiura.piuragopiura_backend.security.UsuarioAutenticado;
import com.piuragopiura.piuragopiura_backend.service.LugarGuardadoService;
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

import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(LugarGuardadoController.class)
@Import({SecurityConfig.class, JwtAuthFilter.class, LimiteIpFilter.class, LimitadorPorIp.class})
@TestPropertySource(properties = "app.cors.allowed-origin-patterns=http://localhost:*")
class LugarGuardadoControllerTest {

    private static final String ANONIMO = "token-anonimo";
    private static final String REGISTRADO = "token-registrado";

    @Autowired private MockMvc mvc;

    @MockitoBean private LugarGuardadoService lugarGuardadoService;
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

    private static LugarGuardado casa() {
        LugarGuardado l = new LugarGuardado();
        l.setIdLugarGuardado(5L);
        l.setNombre("Casa");
        l.setTipo(TipoLugarGuardado.CASA);
        l.setLatitud(new BigDecimal("-5.194490"));
        l.setLongitud(new BigDecimal("-80.632820"));
        return l;
    }

    @Test
    void sinTokenResponde401YElAnonimo403() throws Exception {
        mvc.perform(get("/api/lugares-guardados")).andExpect(status().isUnauthorized());
        mvc.perform(get("/api/lugares-guardados").header("Authorization", "Bearer " + ANONIMO))
                .andExpect(status().isForbidden());
        verifyNoInteractions(lugarGuardadoService);
    }

    @Test
    void elRegistradoVeSusLugares() throws Exception {
        when(lugarGuardadoService.listar(7L)).thenReturn(List.of(casa()));

        mvc.perform(get("/api/lugares-guardados").header("Authorization", "Bearer " + REGISTRADO))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].idLugarGuardado").value(5))
                .andExpect(jsonPath("$[0].nombre").value("Casa"))
                .andExpect(jsonPath("$[0].tipo").value("CASA"))
                .andExpect(jsonPath("$[0].latitud").value(-5.19449));
    }

    @Test
    void guardarRespondeCreadoConElLugar() throws Exception {
        when(lugarGuardadoService.guardar(7L, "Casa", TipoLugarGuardado.CASA,
                new BigDecimal("-5.194490"), new BigDecimal("-80.632820"))).thenReturn(casa());

        mvc.perform(post("/api/lugares-guardados").header("Authorization", "Bearer " + REGISTRADO)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"nombre\":\"Casa\",\"tipo\":\"CASA\",\"latitud\":-5.194490,\"longitud\":-80.632820}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.idLugarGuardado").value(5));
    }

    @Test
    void sinTipoResponde400() throws Exception {
        mvc.perform(post("/api/lugares-guardados").header("Authorization", "Bearer " + REGISTRADO)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"nombre\":\"Casa\",\"latitud\":-5.19,\"longitud\":-80.63}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.tipo").value("Indica el tipo de lugar"));
        verifyNoInteractions(lugarGuardadoService);
    }

    @Test
    void borrarRespondeSinContenido() throws Exception {
        mvc.perform(delete("/api/lugares-guardados/5").header("Authorization", "Bearer " + REGISTRADO))
                .andExpect(status().isNoContent());
        verify(lugarGuardadoService).borrar(7L, 5L);
    }
}

package com.piuragopiura.piuragopiura_backend.integracion;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * La página pública de "Comparto mi viaje" (/v/{token}) lleva su script dentro
 * del HTML. Si a su CSP propia se sumara la CSP global (script-src 'self'), el
 * navegador aplicaría las dos y bloquearía el script: la página abriría pero
 * nunca mostraría la posición.
 */
@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class ViajeCompartidoPaginaCspIntegracionTest {

    @Autowired private MockMvc mvc;

    @Test
    @DisplayName("la página del viaje compartido lleva una sola CSP, que permite su script")
    void unaSolaCspQuePermiteElScript() throws Exception {
        MvcResult resultado = mvc.perform(get("/v/abcdefghijklmnopqrstuvwxyz012345"))
                .andExpect(status().isOk())
                .andReturn();

        List<String> csp = resultado.getResponse().getHeaders("Content-Security-Policy");
        assertThat(csp).hasSize(1);
        assertThat(csp.get(0)).contains("script-src 'unsafe-inline'");
        assertThat(csp.get(0)).contains("connect-src 'self'");
    }
}

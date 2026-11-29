package com.piuragopiura.piuragopiura_backend.monitoreo;

import org.junit.jupiter.api.Test;

import java.io.IOException;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * logback-spring.xml: logs legibles con requestId en local, JSON (ECS) en el
 * perfil prod para Render, y UTF-8 para que no se rompan las tildes.
 */
class LogbackConfiguracionTest {

    private static String xml() throws IOException {
        try (InputStream in = LogbackConfiguracionTest.class.getResourceAsStream("/logback-spring.xml")) {
            return new String(in.readAllBytes(), StandardCharsets.UTF_8);
        }
    }

    @Test
    void enProduccionLosLogsSonJsonEstructurado() throws IOException {
        String xml = xml();
        assertThat(xml).contains("<springProfile name=\"prod\">");
        assertThat(xml).contains("org.springframework.boot.logging.logback.StructuredLogEncoder");
        assertThat(xml).contains("<format>ecs</format>");
    }

    @Test
    void losLogsLegiblesLlevanElRequestIdYUsanUtf8() throws IOException {
        String xml = xml();
        assertThat(xml).contains("%X{requestId");
        assertThat(xml).contains("<charset>UTF-8</charset>");
    }
}

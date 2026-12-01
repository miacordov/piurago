package com.piuragopiura.piuragopiura_backend;

import org.junit.jupiter.api.Test;

import java.io.IOException;
import java.io.InputStream;
import java.util.Properties;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * Actuator expone health (público, para UptimeRobot), info, metrics y prometheus
 * (estos tres protegidos con el token de monitoreo), y health no muestra detalles.
 */
class ActuatorConfiguracionTest {

    private static Properties propiedades() throws IOException {
        Properties p = new Properties();
        try (InputStream in = ActuatorConfiguracionTest.class.getResourceAsStream("/application.properties")) {
            p.load(in);
        }
        return p;
    }

    @Test
    void actuatorEstaEnElClasspath() {
        assertThat(ActuatorConfiguracionTest.class.getClassLoader()
                .getResource("org/springframework/boot/actuate/endpoint/annotation/Endpoint.class"))
                .as("falta spring-boot-starter-actuator en el pom")
                .isNotNull();
    }

    @Test
    void seExponenHealthInfoMetricsYPrometheus() throws IOException {
        assertThat(propiedades().getProperty("management.endpoints.web.exposure.include"))
                .isEqualTo("health,info,metrics,prometheus");
    }

    @Test
    void elRegistroPrometheusEstaEnElClasspath() {
        assertThat(ActuatorConfiguracionTest.class.getClassLoader()
                .getResource("io/micrometer/prometheusmetrics/PrometheusMeterRegistry.class"))
                .as("falta micrometer-registry-prometheus en el pom")
                .isNotNull();
    }

    @Test
    void elTokenDeMonitoreoVieneDeUnaVariableDeEntorno() throws IOException {
        assertThat(propiedades().getProperty("piurago.monitoreo.token"))
                .isEqualTo("${MONITOREO_TOKEN:}");
    }

    @Test
    void healthNoMuestraDetalles() throws IOException {
        Properties p = propiedades();
        assertThat(p.getProperty("management.endpoint.health.show-details")).isEqualTo("never");
        assertThat(p.getProperty("management.endpoint.health.show-components")).isEqualTo("never");
    }

    @Test
    void infoDiceQueAppEs() throws IOException {
        Properties p = propiedades();
        assertThat(p.getProperty("management.info.env.enabled")).isEqualTo("true");
        assertThat(p.getProperty("info.app.nombre")).isEqualTo("PiuraGo backend");
    }
}

package com.piuragopiura.piuragopiura_backend.config;

import org.junit.jupiter.api.Test;
import org.springframework.core.io.ClassPathResource;
import org.springframework.core.io.support.PropertiesLoaderUtils;

import java.io.IOException;
import java.util.Properties;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * El límite por IP depende de que la IP real se lea bien detrás del proxy. Con
 * "framework" se toma el primer valor de X-Forwarded-For, que escribe el cliente,
 * y cualquiera podría saltarse el límite; "native" (Tomcat) lo lee de derecha a
 * izquierda y solo confía en proxies internos.
 */
class ForwardHeadersConfigTest {

    @Test
    void laIpRealSeResuelveConTomcatYNoConElPrimerValorDelEncabezado() throws IOException {
        Properties props = PropertiesLoaderUtils.loadProperties(new ClassPathResource("application.properties"));

        assertThat(props.getProperty("server.forward-headers-strategy")).isEqualTo("native");
    }
}

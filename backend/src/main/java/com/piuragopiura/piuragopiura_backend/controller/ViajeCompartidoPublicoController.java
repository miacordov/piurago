package com.piuragopiura.piuragopiura_backend.controller;

import com.piuragopiura.piuragopiura_backend.dto.ViajeCompartidoPublicoDTO;
import com.piuragopiura.piuragopiura_backend.security.LimitadorPorIp;
import com.piuragopiura.piuragopiura_backend.service.ViajeCompartidoService;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.io.ClassPathResource;
import org.springframework.http.CacheControl;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RestController;

import java.io.IOException;
import java.io.UncheckedIOException;
import java.nio.charset.StandardCharsets;
import java.util.Map;
import java.util.regex.Pattern;

/**
 * Lo que abre el contacto con el enlace (sin cuenta ni token): la página
 * {@code /v/{token}} y sus datos en {@code /api/publico/viajes-compartidos/{token}}.
 * Los datos tienen límite por IP; ninguno de los dos lleva datos personales.
 */
@RestController
public class ViajeCompartidoPublicoController {

    /** Los tokens son Base64 para URL; cualquier otra cosa ni se consulta. */
    private static final Pattern TOKEN = Pattern.compile("[A-Za-z0-9_-]{20,64}");

    private final ViajeCompartidoService service;
    private final LimitadorPorIp limitador;
    private final String pagina;

    public ViajeCompartidoPublicoController(
            ViajeCompartidoService service,
            @Value("${piurago.seguridad.limite-ip-viaje-compartido-por-minuto:60}") int consultasPorMinuto) {
        this.service = service;
        this.limitador = new LimitadorPorIp(consultasPorMinuto);
        this.pagina = leerPagina();
    }

    @GetMapping("/api/publico/viajes-compartidos/{token}")
    public ResponseEntity<?> datos(@PathVariable String token, HttpServletRequest request) {
        if (!TOKEN.matcher(token).matches()) return ResponseEntity.notFound().build();
        LimitadorPorIp.Resultado resultado = limitador.evaluar(request.getRemoteAddr());
        if (!resultado.permitido()) {
            return ResponseEntity.status(HttpStatus.TOO_MANY_REQUESTS)
                    .header(HttpHeaders.RETRY_AFTER, String.valueOf(resultado.retryAfterSegundos()))
                    .body(Map.of("error", "Demasiadas consultas. Espera "
                            + resultado.retryAfterSegundos() + " s."));
        }
        ViajeCompartidoPublicoDTO datos = service.verPublico(token);
        return ResponseEntity.ok().cacheControl(CacheControl.noStore()).body(datos);
    }

    @GetMapping("/v/{token}")
    public ResponseEntity<String> pagina(@PathVariable String token) {
        if (!TOKEN.matcher(token).matches()) return ResponseEntity.notFound().build();
        return ResponseEntity.ok()
                .contentType(new MediaType(MediaType.TEXT_HTML, StandardCharsets.UTF_8))
                .cacheControl(CacheControl.noStore())
                .header("X-Robots-Tag", "noindex")
                .header("Referrer-Policy", "no-referrer")
                .header("Content-Security-Policy", "default-src 'none'; script-src 'unsafe-inline'; "
                        + "style-src 'unsafe-inline'; connect-src 'self'; base-uri 'none'; form-action 'none'")
                .body(pagina);
    }

    private static String leerPagina() {
        try (var entrada = new ClassPathResource("publico/viaje-compartido.html").getInputStream()) {
            return new String(entrada.readAllBytes(), StandardCharsets.UTF_8);
        } catch (IOException e) {
            throw new UncheckedIOException("Falta la página del viaje compartido", e);
        }
    }
}

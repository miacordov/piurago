package com.piuragopiura.piuragopiura_backend.security;

import jakarta.servlet.DispatcherType;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.web.servlet.FilterRegistrationBean;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.http.HttpStatus;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.authentication.configuration.AuthenticationConfiguration;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.HttpStatusEntryPoint;
import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter;
import org.springframework.security.web.header.writers.CrossOriginResourcePolicyHeaderWriter;
import org.springframework.security.web.header.writers.ReferrerPolicyHeaderWriter;
import org.springframework.security.web.header.writers.StaticHeadersWriter;
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.CorsConfigurationSource;
import org.springframework.web.cors.UrlBasedCorsConfigurationSource;

import java.util.List;

@Configuration
@EnableWebSecurity
public class SecurityConfig {

    private static final Logger log = LoggerFactory.getLogger(SecurityConfig.class);

    /**
     * La API solo devuelve JSON; la política permite además Swagger UI (sus propios
     * scripts y estilos) y prohíbe que otra página la incruste (clickjacking).
     */
    static final String POLITICA_CSP = "default-src 'self'; script-src 'self'; "
            + "style-src 'self' 'unsafe-inline'; img-src 'self' data:; "
            + "frame-ancestors 'none'; base-uri 'none'; form-action 'self'";

    private final JwtAuthFilter jwtAuthFilter;
    private final LimiteIpFilter limiteIpFilter;

    public SecurityConfig(JwtAuthFilter jwtAuthFilter, LimiteIpFilter limiteIpFilter) {
        this.jwtAuthFilter = jwtAuthFilter;
        this.limiteIpFilter = limiteIpFilter;
    }

    /**
     * JwtAuthFilter es un @Component, así que Spring Boot también lo registraría como
     * filtro suelto del servlet, fuera de Spring Security. Si ese corre antes que la
     * cadena de seguridad, autentica en un contexto que la cadena luego reemplaza y la
     * petición queda anónima. Se desactiva ese registro: el filtro corre solo dentro de
     * la cadena (addFilterBefore en filterChain).
     */
    @Bean
    public FilterRegistrationBean<JwtAuthFilter> registroJwtAuthFilter(JwtAuthFilter filtro) {
        FilterRegistrationBean<JwtAuthFilter> registro = new FilterRegistrationBean<>(filtro);
        registro.setEnabled(false);
        return registro;
    }

    @Bean
    public FilterRegistrationBean<LimiteIpFilter> registroLimiteIpFilter(LimiteIpFilter filtro) {
        // Solo debe correr dentro de la cadena de seguridad, no como filtro de servlet global.
        FilterRegistrationBean<LimiteIpFilter> registro = new FilterRegistrationBean<>(filtro);
        registro.setEnabled(false);
        return registro;
    }

    @Bean
    public PasswordEncoder passwordEncoder() {
        return new BCryptPasswordEncoder();
    }

    @Bean
    public AuthenticationManager authenticationManager(AuthenticationConfiguration config) throws Exception {
        return config.getAuthenticationManager();
    }

    @Bean
    public CorsConfigurationSource corsConfigurationSource(
            @Value("${app.cors.allowed-origin-patterns}") List<String> patrones) {
        CorsConfiguration config = new CorsConfiguration();
        config.setAllowedOriginPatterns(patrones);
        config.setAllowedMethods(List.of("GET", "POST", "PUT", "DELETE", "OPTIONS"));
        config.setAllowedHeaders(List.of("Authorization", "Content-Type"));
        config.setMaxAge(3600L);

        UrlBasedCorsConfigurationSource source = new UrlBasedCorsConfigurationSource();
        source.registerCorsConfiguration("/api/**", config);
        return source;
    }

    @Bean
    public SecurityFilterChain filterChain(
            HttpSecurity http,
            @Value("${piurago.monitoreo.token:}") String tokenMonitoreo) throws Exception {
        MonitoreoTokenFilter monitoreoFilter = new MonitoreoTokenFilter(tokenMonitoreo);
        if (!monitoreoFilter.estaConfigurado()) {
            log.warn("MONITOREO_TOKEN no configurado (o con menos de {} caracteres): "
                    + "/actuator/metrics y /actuator/prometheus quedan cerrados", MonitoreoTokenFilter.LARGO_MINIMO);
        }
        http
                .cors(Customizer.withDefaults())
                // CSRF no aplica: la API no usa cookies de sesión, solo el token en la cabecera.
                .csrf(csrf -> csrf.disable())
                .headers(cabeceras -> cabeceras
                        .frameOptions(frame -> frame.deny())
                        .contentSecurityPolicy(csp -> csp.policyDirectives(POLITICA_CSP))
                        .referrerPolicy(ref -> ref.policy(ReferrerPolicyHeaderWriter.ReferrerPolicy.NO_REFERRER))
                        // Otro sitio no puede incrustar las respuestas (observación de OWASP ZAP, regla 90004).
                        // No afecta a la app web: sus llamadas usan CORS, que esta cabecera no bloquea.
                        .crossOriginResourcePolicy(corp -> corp.policy(
                                CrossOriginResourcePolicyHeaderWriter.CrossOriginResourcePolicy.SAME_ORIGIN))
                        .addHeaderWriter(new StaticHeadersWriter("Permissions-Policy",
                                "geolocation=(), camera=(), microphone=(), payment=()")))
                .sessionManagement(session -> session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
                .exceptionHandling(ex -> ex.authenticationEntryPoint(new HttpStatusEntryPoint(HttpStatus.UNAUTHORIZED)))
                .authorizeHttpRequests(auth -> auth
                        // Pase interno de Tomcat a /error tras un 403 o un 404: llega sin token
                        // (la API no tiene sesión) y, si se exigiera autenticación, el cliente
                        // recibiría 401 en lugar del error real. Una petición normal a /error
                        // sigue pidiendo token.
                        .dispatcherTypeMatchers(DispatcherType.ERROR).permitAll()
                        .requestMatchers(
                                "/api/auth/**",
                                "/api/usuarios/anonimo",
                                "/swagger-ui.html",
                                "/swagger-ui/**",
                                "/v3/api-docs/**")
                        .permitAll()
                        // Salud del servicio para un monitor externo: solo responde UP o DOWN.
                        // /actuator/info y cualquier otro endpoint siguen pidiendo token.
                        .requestMatchers(HttpMethod.GET, "/actuator/health", "/actuator/health/**")
                        .permitAll()
                        // Métricas e info: solo con el token de monitoreo (MonitoreoTokenFilter).
                        .requestMatchers("/actuator/**").hasRole("MONITOREO")
                        // "Comparto mi viaje": el contacto abre el enlace sin cuenta. Solo lectura,
                        // con límite por IP y sin datos personales.
                        .requestMatchers(HttpMethod.GET, "/v/*", "/api/publico/viajes-compartidos/*")
                        .permitAll()
                        .requestMatchers(HttpMethod.POST,
                                "/api/historico-congestion/recalcular",
                                "/api/historico-congestion/recalcular-todas").hasRole("REGISTRADO")
                        // El Excel de la congestión es para quien tiene cuenta (congestión con adelanto).
                        .requestMatchers(HttpMethod.GET, "/api/historico-congestion/exportar").hasRole("REGISTRADO")
                        // "Mis lugares" en la cuenta: el anónimo los guarda en su dispositivo.
                        .requestMatchers("/api/lugares-guardados", "/api/lugares-guardados/**").hasRole("REGISTRADO")
                        // Historial de viajes: solo de quien tiene cuenta.
                        .requestMatchers("/api/viajes", "/api/viajes/**").hasRole("REGISTRADO")
                        .requestMatchers("/api/viajes-compartidos", "/api/viajes-compartidos/**").hasRole("REGISTRADO")
                        .anyRequest().authenticated())
                .addFilterBefore(jwtAuthFilter, UsernamePasswordAuthenticationFilter.class)
                .addFilterBefore(limiteIpFilter, JwtAuthFilter.class)
                .addFilterAfter(monitoreoFilter, JwtAuthFilter.class);

        return http.build();
    }
}
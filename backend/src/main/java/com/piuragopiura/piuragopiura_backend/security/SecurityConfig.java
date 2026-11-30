package com.piuragopiura.piuragopiura_backend.security;

import jakarta.servlet.DispatcherType;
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
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.CorsConfigurationSource;
import org.springframework.web.cors.UrlBasedCorsConfigurationSource;

import java.util.List;

@Configuration
@EnableWebSecurity
public class SecurityConfig {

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
    public SecurityFilterChain filterChain(HttpSecurity http) throws Exception {
        http
                .cors(Customizer.withDefaults())
                .csrf(csrf -> csrf.disable())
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
                .addFilterBefore(limiteIpFilter, JwtAuthFilter.class);

        return http.build();
    }
}
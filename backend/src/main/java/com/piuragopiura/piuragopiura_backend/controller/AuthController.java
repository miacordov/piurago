package com.piuragopiura.piuragopiura_backend.controller;

import com.piuragopiura.piuragopiura_backend.exception.LimiteFrecuenciaException;
import com.piuragopiura.piuragopiura_backend.monitoreo.DatosSensibles;
import com.piuragopiura.piuragopiura_backend.service.IntentosLoginService;
import com.piuragopiura.piuragopiura_backend.monitoreo.MetricasPiuraGo;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.security.core.AuthenticationException;

import com.piuragopiura.piuragopiura_backend.dto.AuthResponseDTO;
import com.piuragopiura.piuragopiura_backend.dto.LoginRequestDTO;
import com.piuragopiura.piuragopiura_backend.dto.RegistroRequestDTO;
import com.piuragopiura.piuragopiura_backend.model.UsuarioRegistrado;
import com.piuragopiura.piuragopiura_backend.security.JwtUtil;
import com.piuragopiura.piuragopiura_backend.service.UsuarioService;
import jakarta.validation.Valid;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/auth")
public class AuthController {

    private static final Logger log = LoggerFactory.getLogger(AuthController.class);

    private final UsuarioService usuarioService;
    private final AuthenticationManager authenticationManager;
    private final JwtUtil jwtUtil;
    private final MetricasPiuraGo metricas;
    private final IntentosLoginService intentosLogin;

    public AuthController(UsuarioService usuarioService,
                           AuthenticationManager authenticationManager,
                           JwtUtil jwtUtil,
                           MetricasPiuraGo metricas,
                           IntentosLoginService intentosLogin) {
        this.usuarioService = usuarioService;
        this.authenticationManager = authenticationManager;
        this.jwtUtil = jwtUtil;
        this.metricas = metricas;
        this.intentosLogin = intentosLogin;
    }

    @PostMapping("/registro")
    public AuthResponseDTO registrar(@Valid @RequestBody RegistroRequestDTO request) {
        UsuarioRegistrado creado = usuarioService.registrar(
            request.getNombre(), request.getEmail(), request.getPassword()
        );
        String token = jwtUtil.generarToken(creado.getEmail(), creado.getIdUsuario());
        log.info("Usuario registrado id={}", creado.getIdUsuario());
        return new AuthResponseDTO(token, creado.getEmail(), creado.getNombre());
    }

    @PostMapping("/login")
    public AuthResponseDTO login(@Valid @RequestBody LoginRequestDTO request) {
        try {
            intentosLogin.verificar(request.getEmail());
        } catch (LimiteFrecuenciaException e) {
            log.warn("Login bloqueado por exceso de intentos para {}",
                    DatosSensibles.enmascararCorreo(request.getEmail()));
            throw e;
        }
        try {
            authenticationManager.authenticate(
                new UsernamePasswordAuthenticationToken(request.getEmail(), request.getPassword())
            );
        } catch (AuthenticationException e) {
            // Muchos seguidos pueden ser un ataque de fuerza bruta: se cuentan y se
            // registran sin el correo completo ni la contraseña.
            metricas.login(false);
            intentosLogin.registrarFallo(request.getEmail());
            log.warn("Login fallido para {}", DatosSensibles.enmascararCorreo(request.getEmail()));
            throw e;
        }
        metricas.login(true);
        intentosLogin.registrarExito(request.getEmail());

        UsuarioRegistrado usuario = usuarioService.buscarPorEmail(request.getEmail());

        String token = jwtUtil.generarToken(usuario.getEmail(), usuario.getIdUsuario());
        log.info("Login correcto usuario id={}", usuario.getIdUsuario());
        return new AuthResponseDTO(token, usuario.getEmail(), usuario.getNombre());
    }
}
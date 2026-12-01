package com.piuragopiura.piuragopiura_backend.exception;

import com.piuragopiura.piuragopiura_backend.monitoreo.RegistroPeticionesFilter;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.slf4j.MDC;
import org.springframework.beans.TypeMismatchException;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.HttpStatusCode;
import org.springframework.http.ResponseEntity;
import org.springframework.http.converter.HttpMessageNotReadableException;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.security.authentication.BadCredentialsException;
import org.springframework.security.core.AuthenticationException;
import org.springframework.validation.FieldError;
import org.springframework.web.ErrorResponse;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

import java.util.HashMap;
import java.util.Map;

/**
 * Manejo centralizado de errores. Cada respuesta de error es un JSON corto y
 * cada error queda en el log con el nivel que corresponde:
 * WARN para errores del cliente (4xx) y ERROR, con la traza, para los
 * inesperados (5xx). Al usuario nunca se le muestran detalles internos: solo el
 * requestId para buscar el caso en los logs.
 */
@RestControllerAdvice
public class GlobalExceptionHandler {

    private static final Logger log = LoggerFactory.getLogger(GlobalExceptionHandler.class);

    @ExceptionHandler(IllegalArgumentException.class)
    public ResponseEntity<Map<String, String>> handleIllegalArgument(IllegalArgumentException ex) {
        log.warn("Solicitud rechazada: {}", ex.getMessage());
        return respuesta(HttpStatus.BAD_REQUEST, ex.getMessage());
    }

    @ExceptionHandler(RecursoNoEncontradoException.class)
    public ResponseEntity<Map<String, String>> handleNoEncontrado(RecursoNoEncontradoException ex) {
        log.warn("Recurso no encontrado: {}", ex.getMessage());
        return respuesta(HttpStatus.NOT_FOUND, ex.getMessage());
    }

    @ExceptionHandler(MethodArgumentNotValidException.class)
    public ResponseEntity<Map<String, String>> handleValidation(MethodArgumentNotValidException ex) {
        Map<String, String> errores = new HashMap<>();
        for (FieldError error : ex.getBindingResult().getFieldErrors()) {
            errores.put(error.getField(), error.getDefaultMessage());
        }
        // Solo los nombres de los campos: los valores pueden ser datos personales.
        log.warn("Validación fallida en los campos {}", errores.keySet());
        return ResponseEntity.status(HttpStatus.BAD_REQUEST).body(errores);
    }

    @ExceptionHandler(BadCredentialsException.class)
    public ResponseEntity<Map<String, String>> handleBadCredentials(BadCredentialsException ex) {
        return respuesta(HttpStatus.UNAUTHORIZED, "Credenciales inválidas");
    }

    @ExceptionHandler({HttpMessageNotReadableException.class, TypeMismatchException.class})
    public ResponseEntity<Map<String, String>> handleMalFormado(Exception ex) {
        log.warn("Solicitud mal formada: {}", ex.getClass().getSimpleName());
        return respuesta(HttpStatus.BAD_REQUEST, "Solicitud mal formada");
    }

    /**
     * Todo lo demás. Las excepciones de Spring Security se relanzan para que las
     * responda la cadena de seguridad (401/403), y las de Spring MVC conservan su
     * estado (405, 415...). Lo verdaderamente inesperado es un 500.
     */
    @ExceptionHandler(Exception.class)
    public ResponseEntity<Map<String, String>> handleInesperado(Exception ex) throws Exception {
        if (ex instanceof AccessDeniedException || ex instanceof AuthenticationException) {
            throw ex;
        }
        if (ex instanceof ErrorResponse errorResponse) {
            HttpStatusCode estado = errorResponse.getStatusCode();
            log.warn("Solicitud rechazada por Spring MVC: {} ({})", ex.getClass().getSimpleName(), estado.value());
            return respuesta(estado, "Solicitud no válida");
        }
        log.error("Error inesperado", ex);
        return respuesta(HttpStatus.INTERNAL_SERVER_ERROR, "Error interno del servidor");
    }

    private static ResponseEntity<Map<String, String>> respuesta(HttpStatusCode estado, String mensaje) {
        Map<String, String> body = new HashMap<>();
        body.put("error", mensaje);
        String requestId = MDC.get(RegistroPeticionesFilter.CLAVE_MDC);
        if (requestId != null) {
            body.put("requestId", requestId);
        }
        return ResponseEntity.status(estado).body(body);
    }

    /** Función solo para cuentas registradas: 403 con el motivo. */
    @ExceptionHandler(SoloRegistradosException.class)
    public ResponseEntity<Map<String, String>> handleSoloRegistrados(SoloRegistradosException ex) {
        return respuesta(HttpStatus.FORBIDDEN, ex.getMessage());
    }

    /** Límite de frecuencia de los reportes GPS (o de otra operación): 429 con Retry-After. */
    @ExceptionHandler(LimiteFrecuenciaException.class)
    public ResponseEntity<Map<String, String>> handleLimiteFrecuencia(LimiteFrecuenciaException ex) {
        log.warn("Límite de frecuencia superado: {}", ex.getMessage());
        ResponseEntity<Map<String, String>> base = respuesta(HttpStatus.TOO_MANY_REQUESTS, ex.getMessage());
        return ResponseEntity.status(base.getStatusCode())
                .header(HttpHeaders.RETRY_AFTER, String.valueOf(ex.getRetryAfterSegundos()))
                .body(base.getBody());
    }

    /** Reporte GPS imposible (velocidad irreal o lejos del recorrido): 422. */
    @ExceptionHandler(ReporteImplausibleException.class)
    public ResponseEntity<Map<String, String>> handleReporteImplausible(ReporteImplausibleException ex) {
        log.warn("Reporte GPS descartado por implausible: {}", ex.getMessage());
        return respuesta(HttpStatus.UNPROCESSABLE_ENTITY, ex.getMessage());
    }
}

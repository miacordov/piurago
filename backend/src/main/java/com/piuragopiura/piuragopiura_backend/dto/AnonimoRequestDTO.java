package com.piuragopiura.piuragopiura_backend.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

/**
 * Alta o reingreso de un pasajero anónimo. Solo se aceptan letras, números y
 * los separadores que usa la app (- _ . :): un carácter de control (por ejemplo
 * U+0000) llegaba hasta PostgreSQL y provocaba un error 500 (hallazgo de OWASP ZAP).
 */
public record AnonimoRequestDTO(
        @NotBlank @Size(max = 64)
        @Pattern(regexp = "[A-Za-z0-9._:-]+", message = "El identificador del dispositivo tiene caracteres no permitidos")
        String deviceUuid,
        @Size(max = 20)
        @Pattern(regexp = "[A-Za-z0-9 ._-]*", message = "El tipo de dispositivo tiene caracteres no permitidos")
        String tipoDispositivo
) {
}

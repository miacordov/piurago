package com.piuragopiura.piuragopiura_backend.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

public class RegistroRequestDTO {

    @NotBlank
    @Size(max = 120)
    // Sin caracteres de control (U+0000 provoca un error en PostgreSQL).
    @Pattern(regexp = "[^\\p{Cntrl}]+", message = "El nombre tiene caracteres no permitidos")
    private String nombre;

    @NotBlank
    @Email
    private String email;

    @NotBlank
    @Size(min = 8, message = "La password debe tener al menos 8 caracteres")
    private String password;

    public String getNombre() { return nombre; }
    public void setNombre(String nombre) { this.nombre = nombre; }

    public String getEmail() { return email; }
    public void setEmail(String email) { this.email = email; }

    public String getPassword() { return password; }
    public void setPassword(String password) { this.password = password; }
}
package com.piuragopiura.piuragopiura_backend.dto;

public class AuthResponseDTO {
    private String token;
    private String email;
    /** Nombre con el que se registró; la app lo usa para saludar. */
    private String nombre;

    public AuthResponseDTO(String token, String email, String nombre) {
        this.token = token;
        this.email = email;
        this.nombre = nombre;
    }

    public String getToken() { return token; }
    public String getEmail() { return email; }
    public String getNombre() { return nombre; }
}

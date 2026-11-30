package com.piuragopiura.piuragopiura_backend.service;

/**
 * Bloqueo temporal de una cuenta tras varios logins fallidos (OWASP API2).
 * Complementa el límite por IP de LimiteIpFilter: frena también los ataques que
 * reparten los intentos sobre una misma cuenta entre muchas IP.
 */
public interface IntentosLoginService {

    /** Lanza LimiteFrecuenciaException (429) si la cuenta está bloqueada. */
    void verificar(String email);

    void registrarFallo(String email);

    /** Un login correcto borra los fallos acumulados de la cuenta. */
    void registrarExito(String email);
}

package com.piuragopiura.piuragopiura_backend.exception;

/** Algo que el anónimo no puede ver: responde 403 con una invitación a crear la cuenta. */
public class SoloRegistradosException extends RuntimeException {

    public SoloRegistradosException(String mensaje) {
        super(mensaje);
    }
}

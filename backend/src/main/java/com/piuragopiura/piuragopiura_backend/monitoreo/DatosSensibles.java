package com.piuragopiura.piuragopiura_backend.monitoreo;

/**
 * Datos personales que pueden aparecer en un log. Se enmascaran para que los
 * logs sirvan para diagnosticar sin exponer a los usuarios (RNF-08).
 */
public final class DatosSensibles {

    private static final String OCULTO = "***";

    private DatosSensibles() {
    }

    /** "ana.perez@gmail.com" se registra como "a***@gmail.com". */
    public static String enmascararCorreo(String correo) {
        if (correo == null) {
            return OCULTO;
        }
        int arroba = correo.indexOf('@');
        if (arroba < 1 || arroba == correo.length() - 1) {
            return OCULTO;
        }
        return correo.charAt(0) + OCULTO + correo.substring(arroba);
    }
}

package com.piuragopiura.piuragopiura_backend.model;

/** Tipo de un lugar de "Mis lugares". Casa, Estudio y Trabajo hay uno de cada uno por usuario. */
public enum TipoLugarGuardado {
    CASA, ESTUDIO, TRABAJO, PARADERO, OTRO;

    /** Un usuario tiene una sola casa, un solo estudio y un solo trabajo: guardar otro lo reemplaza. */
    public boolean esUnico() {
        return this == CASA || this == ESTUDIO || this == TRABAJO;
    }
}

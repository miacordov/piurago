package com.piuragopiura.piuragopiura_backend.service;

public interface LimpiezaUsuariosService {

    /** Borra los usuarios anónimos inactivos y devuelve cuántos borró. */
    int borrarAnonimosInactivos();
}

package com.piuragopiura.piuragopiura_backend.service.impl;

import com.piuragopiura.piuragopiura_backend.dto.CrearViajeCompartidoDTO;
import com.piuragopiura.piuragopiura_backend.dto.PosicionCompartidaDTO;
import com.piuragopiura.piuragopiura_backend.dto.ViajeCompartidoCreadoDTO;
import com.piuragopiura.piuragopiura_backend.dto.ViajeCompartidoPublicoDTO;
import com.piuragopiura.piuragopiura_backend.repository.RutaRepository;
import com.piuragopiura.piuragopiura_backend.repository.UsuarioRepository;
import com.piuragopiura.piuragopiura_backend.repository.ViajeCompartidoRepository;
import com.piuragopiura.piuragopiura_backend.service.ViajeCompartidoService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import com.piuragopiura.piuragopiura_backend.exception.RecursoNoEncontradoException;
import com.piuragopiura.piuragopiura_backend.exception.SoloRegistradosException;
import com.piuragopiura.piuragopiura_backend.model.Ruta;
import com.piuragopiura.piuragopiura_backend.model.Usuario;
import com.piuragopiura.piuragopiura_backend.model.UsuarioRegistrado;
import com.piuragopiura.piuragopiura_backend.model.ViajeCompartido;
import org.springframework.transaction.annotation.Transactional;

import java.math.RoundingMode;
import java.security.SecureRandom;
import java.time.Clock;
import java.time.Duration;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.util.Base64;
import java.util.List;
import java.util.Set;

@Service
public class ViajeCompartidoServiceImpl implements ViajeCompartidoService {

    private final ViajeCompartidoRepository repository;
    private final UsuarioRepository usuarioRepository;
    private final RutaRepository rutaRepository;
    private final Clock reloj;
    private final SecureRandom azar;

    @Autowired
    public ViajeCompartidoServiceImpl(ViajeCompartidoRepository repository, UsuarioRepository usuarioRepository,
                                      RutaRepository rutaRepository) {
        this(repository, usuarioRepository, rutaRepository, Clock.system(ZoneId.of("America/Lima")),
                new SecureRandom());
    }

    ViajeCompartidoServiceImpl(ViajeCompartidoRepository repository, UsuarioRepository usuarioRepository,
                               RutaRepository rutaRepository, Clock reloj, SecureRandom azar) {
        this.repository = repository;
        this.usuarioRepository = usuarioRepository;
        this.rutaRepository = rutaRepository;
        this.reloj = reloj;
        this.azar = azar;
    }

    /** El enlace dura como máximo esto, aunque nadie lo termine. */
    static final Duration DURACION = Duration.ofHours(3);
    static final int LARGO_DESTINO = 80;
    static final Set<String> ETAPAS = Set.of("CAMINANDO", "ESPERANDO", "A_BORDO");
    private static final String YA_TERMINO = "Este viaje compartido ya terminó";

    @Override
    @Transactional
    public ViajeCompartidoCreadoDTO crear(Long idUsuario, CrearViajeCompartidoDTO request) {
        Usuario usuario = usuarioRepository.findById(idUsuario)
                .orElseThrow(() -> new RecursoNoEncontradoException("Usuario no encontrado: " + idUsuario));
        if (!(usuario instanceof UsuarioRegistrado)) {
            throw new SoloRegistradosException("Crea tu cuenta gratis para compartir tu viaje");
        }
        Ruta ruta = request.idRuta() == null ? null : rutaRepository.findById(request.idRuta())
                .orElseThrow(() -> new RecursoNoEncontradoException("Ruta no encontrada: " + request.idRuta()));
        LocalDateTime ahora = LocalDateTime.now(reloj);

        // Un solo enlace abierto por persona: el anterior deja de mostrar dónde va.
        for (ViajeCompartido abierto : repository.findByUsuarioIdUsuarioAndTerminadoEnIsNull(idUsuario)) {
            cerrar(abierto, ahora);
            repository.save(abierto);
        }

        ViajeCompartido v = new ViajeCompartido();
        v.setToken(nuevoToken());
        v.setUsuario(usuario);
        v.setRuta(ruta);
        String destino = request.destinoNombre().strip();
        v.setDestinoNombre(destino.length() > LARGO_DESTINO ? destino.substring(0, LARGO_DESTINO) : destino);
        v.setCreadoEn(ahora);
        v.setVenceEn(ahora.plus(DURACION));
        ViajeCompartido guardado = repository.save(v);
        return new ViajeCompartidoCreadoDTO(guardado.getToken(), "/v/" + guardado.getToken(), guardado.getVenceEn());
    }

    @Override
    @Transactional
    public void actualizarPosicion(Long idUsuario, String token, PosicionCompartidaDTO posicion) {
        ViajeCompartido v = deLaUsuaria(idUsuario, token);
        LocalDateTime ahora = LocalDateTime.now(reloj);
        if (!abierto(v, ahora)) throw new RecursoNoEncontradoException(YA_TERMINO);
        CoordenadasPeru.validar(posicion.latitud(), posicion.longitud());
        if (posicion.etapa() != null && !ETAPAS.contains(posicion.etapa())) {
            throw new IllegalArgumentException("Etapa desconocida: " + posicion.etapa());
        }
        if (posicion.paraderosRestantes() != null && posicion.paraderosRestantes() < 0) {
            throw new IllegalArgumentException("Los paraderos restantes no pueden ser negativos");
        }
        v.setLatitud(posicion.latitud().setScale(6, RoundingMode.HALF_UP));
        v.setLongitud(posicion.longitud().setScale(6, RoundingMode.HALF_UP));
        v.setPosicionEn(ahora);
        v.setEtapa(posicion.etapa());
        v.setParaderosRestantes(posicion.paraderosRestantes());
        repository.save(v);
    }

    @Override
    @Transactional
    public void terminar(Long idUsuario, String token) {
        ViajeCompartido v = deLaUsuaria(idUsuario, token);
        if (v.getTerminadoEn() != null) return;
        cerrar(v, LocalDateTime.now(reloj));
        repository.save(v);
    }

    @Override
    @Transactional
    public int cerrarVencidos() {
        LocalDateTime ahora = LocalDateTime.now(reloj);
        List<ViajeCompartido> vencidos = repository.findByTerminadoEnIsNullAndVenceEnBefore(ahora);
        for (ViajeCompartido v : vencidos) {
            cerrar(v, ahora);
            repository.save(v);
        }
        return vencidos.size();
    }

    @Override
    @Transactional(readOnly = true)
    public ViajeCompartidoPublicoDTO verPublico(String token) {
        ViajeCompartido v = repository.findByToken(token)
                .orElseThrow(() -> new RecursoNoEncontradoException("No encontramos ese viaje compartido"));
        LocalDateTime ahora = LocalDateTime.now(reloj);
        String linea = v.getRuta() == null ? null
                : v.getRuta().getCodigo() != null && !v.getRuta().getCodigo().isBlank()
                ? v.getRuta().getCodigo() : v.getRuta().getNombre();
        if (!abierto(v, ahora)) {
            String estado = v.getTerminadoEn() != null ? "TERMINADO" : "VENCIDO";
            return new ViajeCompartidoPublicoDTO(estado, v.getDestinoNombre(), linea, null, null, null, null, null);
        }
        return new ViajeCompartidoPublicoDTO("EN_CAMINO", v.getDestinoNombre(), linea, v.getLatitud(),
                v.getLongitud(), v.getPosicionEn(), v.getEtapa(), v.getParaderosRestantes());
    }

    /** El viaje del token si es de la usuaria; si no, 404 (sin decir de quién es). */
    private ViajeCompartido deLaUsuaria(Long idUsuario, String token) {
        return repository.findByToken(token)
                .filter(v -> v.getUsuario() != null && idUsuario.equals(v.getUsuario().getIdUsuario()))
                .orElseThrow(() -> new RecursoNoEncontradoException("No encontramos ese viaje compartido"));
    }

    private static boolean abierto(ViajeCompartido v, LocalDateTime ahora) {
        return v.getTerminadoEn() == null && ahora.isBefore(v.getVenceEn());
    }

    /** Termina el viaje y borra la posición: después solo queda el destino. */
    private static void cerrar(ViajeCompartido v, LocalDateTime ahora) {
        v.setTerminadoEn(ahora);
        v.setLatitud(null);
        v.setLongitud(null);
        v.setPosicionEn(null);
        v.setEtapa(null);
        v.setParaderosRestantes(null);
    }

    /** 32 bytes al azar en Base64 para URL (43 caracteres): imposible de adivinar. */
    private String nuevoToken() {
        byte[] bytes = new byte[32];
        azar.nextBytes(bytes);
        return Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
    }
}

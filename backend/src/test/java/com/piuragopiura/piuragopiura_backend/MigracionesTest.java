package com.piuragopiura.piuragopiura_backend;

import org.junit.jupiter.api.Test;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * Revisa los archivos SQL sin conectarse a ninguna base: las pruebas corren desde
 * backend/, igual que el perfil "carga" (que lee db/ con rutas relativas).
 */
class MigracionesTest {

    private static String leer(String ruta) throws IOException {
        return Files.readString(Path.of(ruta), StandardCharsets.UTF_8);
    }

    @Test
    void laMigracionCreaElIndicePorFechaDeReporteGpsSinFallarSiYaExiste() throws IOException {
        String sql = leer("db/migraciones/003_indice_reporte_gps_fecha.sql");

        assertThat(sql).containsIgnoringCase(
                "CREATE INDEX IF NOT EXISTS idx_reporte_gps_fecha ON reporte_gps (fecha_hora)");
    }

    @Test
    void elEsquemaInicialYaTraeElIndice() throws IOException {
        assertThat(leer("db/schema.sql")).contains("idx_reporte_gps_fecha");
    }

    @Test
    void elPerfilDeCargaAplicaLaMigracion() throws IOException {
        assertThat(leer("src/main/resources/application-carga.properties"))
                .contains("file:db/migraciones/003_indice_reporte_gps_fecha.sql");
    }

    @Test
    void laMigracion004CreaMisLugaresSinFallarSiYaExiste() throws IOException {
        String sql = leer("db/migraciones/004_lugar_guardado.sql");

        assertThat(sql).containsIgnoringCase("CREATE TABLE IF NOT EXISTS lugar_guardado");
        assertThat(sql).containsIgnoringCase("REFERENCES usuario (id_usuario) ON DELETE CASCADE");
        assertThat(sql).containsIgnoringCase("UNIQUE (id_usuario, nombre)");
    }

    @Test
    void elEsquemaInicialYElPerfilDeCargaTraenMisLugares() throws IOException {
        assertThat(leer("db/schema.sql")).contains("CREATE TABLE lugar_guardado");
        assertThat(leer("src/main/resources/application-carga.properties"))
                .contains("file:db/migraciones/004_lugar_guardado.sql");
    }

    @Test
    void laMigracion005CreaElHistorialDeViajesSinElRecorridoGps() throws IOException {
        String sql = leer("db/migraciones/005_viaje.sql");

        assertThat(sql).containsIgnoringCase("CREATE TABLE IF NOT EXISTS viaje");
        assertThat(sql).containsIgnoringCase("REFERENCES usuario (id_usuario) ON DELETE CASCADE");
        assertThat(sql).containsIgnoringCase("partida_latitud");
        assertThat(sql).containsIgnoringCase("llegada_latitud");
        assertThat(sql).doesNotContainIgnoringCase("recorrido");
        assertThat(leer("db/schema.sql")).contains("CREATE TABLE viaje");
        assertThat(leer("src/main/resources/application-carga.properties"))
                .contains("file:db/migraciones/005_viaje.sql");
    }

    @Test
    void laMigracion006CreaElViajeCompartidoConTokenUnico() throws IOException {
        String sql = leer("db/migraciones/006_viaje_compartido.sql");

        assertThat(sql).containsIgnoringCase("CREATE TABLE IF NOT EXISTS viaje_compartido");
        assertThat(sql).containsIgnoringCase("token               VARCHAR(64) NOT NULL UNIQUE");
        assertThat(sql).containsIgnoringCase("REFERENCES usuario (id_usuario) ON DELETE CASCADE");
        assertThat(sql).containsIgnoringCase("vence_en");
        assertThat(leer("db/schema.sql")).contains("CREATE TABLE viaje_compartido");
        assertThat(leer("src/main/resources/application-carga.properties"))
                .contains("file:db/migraciones/006_viaje_compartido.sql");
    }

    @Test
    void elSeed003DejaSoloLasLineasDePiuraTransportaYElPerfilDeCargaLoCorreAlFinal() throws IOException {
        String sql = leer("db/seeds/003_lineas_como_piuratransporta.sql");

        assertThat(sql).contains(
                "UPDATE ruta SET activa = FALSE\nWHERE codigo IN ('RD-07', 'RD-12', 'RD-13', 'RD-17')");
        assertThat(sql).contains("UPDATE ruta SET activa = TRUE\nWHERE codigo IN ('RD-18', 'RD-19')");
        assertThat(sql).doesNotContainIgnoringCase("DELETE");
        assertThat(leer("db/seeds/002_rutas_plan_regulador.sql"))
                .doesNotContain("'RD-07'").doesNotContain("'RD-13'");
        assertThat(leer("src/main/resources/application-carga.properties")).contains(
                "file:db/seeds/002_rutas_plan_regulador.sql,file:db/seeds/003_lineas_como_piuratransporta.sql");
    }
}

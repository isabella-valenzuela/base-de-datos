-- =============================================================================
-- Examen Final 1INF33 2025-2 - Pregunta 3 (caso MasSalud)
-- Ejecutar antes: Drops, DDL y DML_Aumentado de la pregunta 3.
-- Nota: el enunciado pide entregar el archivo como P3_<codigo_alumno>.txt
-- =============================================================================

SET SERVEROUTPUT ON;

/* P3a */
-- Devuelve la especialidad con mas citas en un mes y anio dados.
-- Si no hay citas en ese mes y anio, devuelve 'NO EXISTE'.
-- Usa un solo cursor manejado con OPEN-FETCH-CLOSE.
--
-- Desempate: en mayo 2025 Medicina General y Enfermeria tienen 5 citas cada una.
-- Ante empate se elige la especialidad de menor ESPECIALIDAD_ID, para que el
-- resultado no dependa del orden interno de Oracle.
CREATE OR REPLACE FUNCTION fn_especialidad_mas_citas (
    p_mes  IN NUMBER,
    p_anho IN NUMBER
) RETURN VARCHAR2 IS
    CURSOR c_top IS
        SELECT e.DENOMINACION, COUNT(*) AS cantidad
        FROM CITAS_MEDICAS c, PERSONALES_MEDICOS pm, ESPECIALIDADES e
        WHERE c.PERSONAL_ID      = pm.PERSONAL_ID
          AND pm.ESPECIALIDAD_ID = e.ESPECIALIDAD_ID
          AND EXTRACT(MONTH FROM c.FECHA_CITA) = p_mes
          AND EXTRACT(YEAR  FROM c.FECHA_CITA) = p_anho
        GROUP BY e.ESPECIALIDAD_ID, e.DENOMINACION
        ORDER BY COUNT(*) DESC, e.ESPECIALIDAD_ID;

    v_nombre ESPECIALIDADES.DENOMINACION%TYPE;
    v_cant   NUMBER;
BEGIN
    OPEN c_top;
    FETCH c_top INTO v_nombre, v_cant;      -- solo la primera fila: la de mas citas

    IF c_top%NOTFOUND THEN                  -- no hubo citas en ese mes y anio
        CLOSE c_top;
        RETURN 'NO EXISTE';
    END IF;

    CLOSE c_top;
    RETURN v_nombre;
END fn_especialidad_mas_citas;
/


/* P3b */
-- Reporte por especialidad: cada medico de la especialidad y los pacientes que atendio.
-- Usa cursores manejados con FOR LOOP (cursor de medicos y cursor de pacientes).
CREATE OR REPLACE PROCEDURE sp_reporte_especialidad (
    p_especialidad IN VARCHAR2
) IS
    CURSOR c_medicos IS
        SELECT pm.PERSONAL_ID, pm.NOMBRE, pm.APELLIDOS
        FROM PERSONALES_MEDICOS pm, ESPECIALIDADES e
        WHERE pm.ESPECIALIDAD_ID = e.ESPECIALIDAD_ID
          AND UPPER(e.DENOMINACION) = UPPER(p_especialidad)
        ORDER BY pm.PERSONAL_ID;

    CURSOR c_pacientes (pc_personal NUMBER) IS
        SELECT pa.NOMBRE, pa.PRIMER_APELLIDO, c.FECHA_CITA
        FROM CITAS_MEDICAS c, PACIENTES pa
        WHERE c.PACIENTE_ID = pa.PACIENTE_ID
          AND c.PERSONAL_ID = pc_personal
        ORDER BY c.FECHA_CITA, c.HORA_CITA;

    v_hay_medicos BOOLEAN := FALSE;
    v_hay_pacientes BOOLEAN;
BEGIN
    DBMS_OUTPUT.PUT_LINE('REPORTE DE ESPECIALIDAD: ' || UPPER(p_especialidad));
    DBMS_OUTPUT.PUT_LINE('----------------------------------------------------');

    FOR r_med IN c_medicos LOOP
        v_hay_medicos := TRUE;
        DBMS_OUTPUT.PUT_LINE('Médico: ' || r_med.NOMBRE || ' ' || r_med.APELLIDOS);
        DBMS_OUTPUT.PUT_LINE('Pacientes atendidos:');

        v_hay_pacientes := FALSE;
        FOR r_pac IN c_pacientes(r_med.PERSONAL_ID) LOOP
            v_hay_pacientes := TRUE;
            DBMS_OUTPUT.PUT_LINE('   - ' || r_pac.NOMBRE || ' ' || r_pac.PRIMER_APELLIDO ||
                                 ' | Fecha: ' || TO_CHAR(r_pac.FECHA_CITA, 'DD/MM/YYYY'));
        END LOOP;

        IF NOT v_hay_pacientes THEN
            DBMS_OUTPUT.PUT_LINE('   (sin pacientes registrados)');
        END IF;

        DBMS_OUTPUT.PUT_LINE('');
    END LOOP;

    IF NOT v_hay_medicos THEN
        DBMS_OUTPUT.PUT_LINE('No existen médicos para la especialidad indicada.');
    END IF;
END sp_reporte_especialidad;
/


-- =============================================================================
-- Pruebas (casos del enunciado)
-- =============================================================================

-- P3a, caso 1: debe mostrar "Medicina General"
DECLARE
    v_resultado VARCHAR2(100);
BEGIN
    v_resultado := fn_especialidad_mas_citas(5, 2025);
    DBMS_OUTPUT.PUT_LINE('La especialidad con más citas es: ' || v_resultado);
END;
/

-- P3a, caso 2: debe mostrar "NO EXISTE"
DECLARE
    v_resultado VARCHAR2(100);
BEGIN
    v_resultado := fn_especialidad_mas_citas(7, 2024);
    DBMS_OUTPUT.PUT_LINE('La especialidad con más citas es: ' || v_resultado);
END;
/

-- P3b: debe listar a Ana Torres Valdez, María Gómez Rivas, Rosa Salinas Flores,
-- Sofía Ponce Hidalgo y Paty Caballero Gutiérrez, con un paciente cada uno
EXEC sp_reporte_especialidad('Medicina General');

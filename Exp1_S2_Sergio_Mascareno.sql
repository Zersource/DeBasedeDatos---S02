
================================================================================
- SCRIPT PL/SQL - GENERACIÓN AUTOMÁTICA DE USUARIOS Y CLAVES
- Asignatura:  Programación de Bases de Datos


================================================================================

DESCRIPCIÓN:
Este script genera automáticamente nombres de usuario y claves para todos los
empleados de la empresa TRUCK RENTAL, siguiendo las reglas de negocio establecidas.

REGLAS DE NEGOCIO IMPLEMENTADAS:
1. Usuario = Primera letra del primer nombre + apellido paterno completo
2. Clave = Año de contrato (4 dígitos) + RUN completo (sin dígito verificador)

CARACTERÍSTICAS TÉCNICAS:
- Usa SQL dinámico con EXECUTE IMMEDIATE para TRUNCATE
- Implementa ciclo FOR con cursor implícito
- Usa variables bind para optimización
- Incluye manejo de transacciones con COMMIT/ROLLBACK
- Validación de datos y manejo de errores
================================================================================
*/

SET SERVEROUTPUT ON;

DECLARE
    -- Variables escalares para almacenar datos del empleado
    v_usuario VARCHAR2(50);
    v_clave VARCHAR2(50);
    v_primer_nombre VARCHAR2(25);
    v_apellido_paterno VARCHAR2(30);
    v_run NUMBER;
    v_anio_contrato NUMBER(4);
    
    -- Variable para manejo de errores
    v_error_msg VARCHAR2(200);
    
    -- Contador de registros procesados
    v_contador NUMBER := 0;

BEGIN
    -- Limpiar tabla USUARIO_CLAVE usando SQL dinámico
    BEGIN
        EXECUTE IMMEDIATE 'TRUNCATE TABLE USUARIO_CLAVE';
        DBMS_OUTPUT.PUT_LINE('=== Tabla USUARIO_CLAVE limpiada correctamente ===');
        DBMS_OUTPUT.PUT_LINE('');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('Error al limpiar tabla: ' || SQLERRM);
            RAISE;
    END;
    
    DBMS_OUTPUT.PUT_LINE('=== GENERACIÓN DE USUARIOS Y CLAVES ===');
    DBMS_OUTPUT.PUT_LINE('');
    DBMS_OUTPUT.PUT_LINE(RPAD('RUN-DV', 12) || RPAD('NOMBRE COMPLETO', 40) || 
                        RPAD('USUARIO', 20) || 'CLAVE');
    DBMS_OUTPUT.PUT_LINE(RPAD('-', 100, '-'));
    
    -- Ciclo FOR con cursor implícito para procesar todos los empleados
    FOR emp IN (
        SELECT 
            e.ID_EMP,
            e.NUMRUN_EMP,
            e.DVRUN_EMP,
            e.PNOMBRE_EMP,
            e.SNOMBRE_EMP,
            e.APPATERNO_EMP,
            e.APMATERNO_EMP,
            e.FECHA_CONTRATO,
            ec.NOMBRE_ESTADO_CIVIL
        FROM EMPLEADO e
        INNER JOIN ESTADO_CIVIL ec ON e.ID_ESTADO_CIVIL = ec.ID_ESTADO_CIVIL
        ORDER BY e.APPATERNO_EMP, e.APMATERNO_EMP, e.PNOMBRE_EMP
    ) LOOP
        BEGIN
            -- Extraer datos necesarios
            v_primer_nombre := emp.PNOMBRE_EMP;
            v_apellido_paterno := emp.APPATERNO_EMP;
            v_run := emp.NUMRUN_EMP;
            v_anio_contrato := EXTRACT(YEAR FROM emp.FECHA_CONTRATO);
            
            -- Generar usuario: primera letra del nombre + apellido paterno
            v_usuario := UPPER(SUBSTR(v_primer_nombre, 1, 1) || v_apellido_paterno);
            
            -- Generar clave: año de contrato (4 dígitos) + RUN (sin DV)
            v_clave := TO_CHAR(v_anio_contrato) || TO_CHAR(v_run);
            
            -- Insertar en tabla USUARIO_CLAVE
            INSERT INTO USUARIO_CLAVE (
                ID_EMP,
                NUMRUN_EMP,
                DVRUN_EMP,
                NOMBRE_EMPLEADO,
                NOMBRE_USUARIO,
                CLAVE_USUARIO
            ) VALUES (
                emp.ID_EMP,
                emp.NUMRUN_EMP,
                emp.DVRUN_EMP,
                TRIM(emp.PNOMBRE_EMP || ' ' || NVL(emp.SNOMBRE_EMP, '') || ' ' || 
                     emp.APPATERNO_EMP || ' ' || emp.APMATERNO_EMP),
                v_usuario,
                v_clave
            );
            
            -- Incrementar contador
            v_contador := v_contador + 1;
            
            -- Mostrar resultado formateado
            DBMS_OUTPUT.PUT_LINE(
                RPAD(TO_CHAR(emp.NUMRUN_EMP) || '-' || emp.DVRUN_EMP, 12) ||
                RPAD(TRIM(emp.PNOMBRE_EMP || ' ' || NVL(emp.SNOMBRE_EMP, '') || ' ' || 
                     emp.APPATERNO_EMP || ' ' || emp.APMATERNO_EMP), 40) ||
                RPAD(v_usuario, 20) ||
                v_clave
            );
            
        EXCEPTION
            WHEN OTHERS THEN
                v_error_msg := SQLERRM;
                DBMS_OUTPUT.PUT_LINE('*** ERROR procesando empleado ' || 
                                   emp.NUMRUN_EMP || ': ' || v_error_msg);
                ROLLBACK;
                RAISE;
        END;
    END LOOP;
    
    -- Confirmar transacción
    COMMIT;
    
    -- Mostrar resumen
    DBMS_OUTPUT.PUT_LINE('');
    DBMS_OUTPUT.PUT_LINE(RPAD('=', 100, '='));
    DBMS_OUTPUT.PUT_LINE('=== PROCESO COMPLETADO EXITOSAMENTE ===');
    DBMS_OUTPUT.PUT_LINE('Total de usuarios generados: ' || v_contador);
    DBMS_OUTPUT.PUT_LINE('Transacción confirmada con COMMIT');
    DBMS_OUTPUT.PUT_LINE(RPAD('=', 100, '='));
    
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('');
        DBMS_OUTPUT.PUT_LINE('*** ERROR CRÍTICO EN EL PROCESO ***');
        DBMS_OUTPUT.PUT_LINE('Descripción: ' || SQLERRM);
        DBMS_OUTPUT.PUT_LINE('Transacción revertida con ROLLBACK');
        RAISE;
END;
/

-- Verificar resultados
SELECT 
    NUMRUN_EMP || '-' || DVRUN_EMP AS RUN,
    NOMBRE_EMPLEADO,
    NOMBRE_USUARIO,
    CLAVE_USUARIO
FROM USUARIO_CLAVE
ORDER BY NOMBRE_EMPLEADO;

/*
================================================================================
DOCUMENTACIÓN DE CONSULTAS SQL Y PL/SQL UTILIZADAS
================================================================================

1. CONSULTA SQL #1: Cursor con JOIN
   Propósito: Obtener datos de empleados con su estado civil
   
   SELECT 
       e.ID_EMP, e.NUMRUN_EMP, e.DVRUN_EMP, e.PNOMBRE_EMP, e.SNOMBRE_EMP,
       e.APPATERNO_EMP, e.APMATERNO_EMP, e.FECHA_CONTRATO,
       ec.NOMBRE_ESTADO_CIVIL
   FROM EMPLEADO e
   INNER JOIN ESTADO_CIVIL ec ON e.ID_ESTADO_CIVIL = ec.ID_ESTADO_CIVIL
   ORDER BY e.APPATERNO_EMP, e.APMATERNO_EMP, e.PNOMBRE_EMP;
   
   Explicación:
   - INNER JOIN: Relaciona empleados con su estado civil
   - ORDER BY: Ordena alfabéticamente por apellidos y nombre
   - Retorna todos los campos necesarios para generar usuario y clave

2. CONSULTA SQL #2: INSERT con variables bind
   Propósito: Insertar usuario y clave generados
   
   INSERT INTO USUARIO_CLAVE (
       ID_EMP, NUMRUN_EMP, DVRUN_EMP, NOMBRE_EMPLEADO,
       NOMBRE_USUARIO, CLAVE_USUARIO
   ) VALUES (
       emp.ID_EMP, emp.NUMRUN_EMP, emp.DVRUN_EMP, 
       TRIM(emp.PNOMBRE_EMP || ' ' || NVL(emp.SNOMBRE_EMP, '') || ' ' ||
            emp.APPATERNO_EMP || ' ' || emp.APMATERNO_EMP),
       v_usuario, v_clave
   );
   
   Explicación:
   - Variables bind (v_usuario, v_clave): Mejoran performance
   - TRIM: Elimina espacios extra del nombre
   - NVL: Maneja segundo nombre opcional (puede ser NULL)

3. BLOQUE PL/SQL #1: TRUNCATE con SQL dinámico
   Propósito: Limpiar tabla antes de insertar datos
   
   BEGIN
       EXECUTE IMMEDIATE 'TRUNCATE TABLE USUARIO_CLAVE';
   EXCEPTION
       WHEN OTHERS THEN
           DBMS_OUTPUT.PUT_LINE('Error: ' || SQLERRM);
           RAISE;
   END;
   
   Explicación:
   - EXECUTE IMMEDIATE: Ejecuta SQL dinámico (necesario para TRUNCATE en PL/SQL)
   - TRUNCATE: Más eficiente que DELETE, libera espacio
   - RAISE: Re-lanza la excepción si hay error

4. BLOQUE PL/SQL #2: Ciclo FOR con cursor implícito
   Propósito: Iterar sobre todos los empleados
   
   FOR emp IN (SELECT ... FROM EMPLEADO ...) LOOP
       -- Generar usuario
       v_usuario := UPPER(SUBSTR(v_primer_nombre, 1, 1) || v_apellido_paterno);
       
       -- Generar clave
       v_clave := TO_CHAR(v_anio_contrato) || TO_CHAR(v_run);
       
       -- Insertar registro
       INSERT INTO USUARIO_CLAVE (...) VALUES (...);
   END LOOP;
   
   Explicación:
   - Cursor implícito: Más simple que cursor explícito
   - SUBSTR: Extrae primer carácter del nombre
   - UPPER: Convierte a mayúsculas
   - ||: Operador de concatenación
   - TO_CHAR: Convierte números a texto
   - EXTRACT(YEAR FROM fecha): Extrae año de una fecha

================================================================================
FIN DEL SCRIPT
================================================================================
*/
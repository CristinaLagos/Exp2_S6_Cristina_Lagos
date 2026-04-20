-- =========================================
-- CASO 1: RECAUDACIONES AÑO ANTERIOR
-- =========================================

CREATE TABLE RECAUDACION_BONOS_MEDICOS AS
SELECT 
    m.rut_med || '-' || m.dv_run AS RUT_MEDICO,
    m.pnombre || ' ' || m.apaterno || ' ' || m.amaterno AS NOMBRE_MEDICO,
    ROUND(SUM(bc.costo)) AS TOTAL_RECAUDADO,
    u.nombre AS UNIDAD_MEDICA
FROM bono_consulta bc
JOIN medico m ON bc.rut_med = m.rut_med
JOIN unidad_consulta u ON m.uni_id = u.uni_id
JOIN cargo c ON m.car_id = c.car_id
WHERE c.car_id NOT IN (100, 500, 600)
AND EXTRACT(YEAR FROM bc.fecha_bono) = EXTRACT(YEAR FROM SYSDATE) - 1
GROUP BY 
    m.rut_med, m.dv_run,
    m.pnombre, m.apaterno, m.amaterno,
    u.nombre
ORDER BY TOTAL_RECAUDADO ASC;


-- =========================================
-- CASO 2: PÉRDIDAS POR ESPECIALIDAD
-- =========================================

SELECT 
    e.nombre AS ESPECIALIDAD_MEDICA,
    COUNT(bc.id_bono) AS CANTIDAD_BONOS,
    ROUND(SUM(bc.costo)) AS MONTO_PERDIDA,
    MIN(bc.fecha_bono) AS FECHA_BONO,
    CASE 
        WHEN EXTRACT(YEAR FROM MIN(bc.fecha_bono)) >= EXTRACT(YEAR FROM SYSDATE) - 1 
        THEN 'COBRABLE'
        ELSE 'INCOBRABLE'
    END AS ESTADO_DE_COBRO
FROM especialidad_medica e
JOIN bono_consulta bc ON e.esp_id = bc.esp_id
WHERE bc.id_bono IN (
    SELECT id_bono FROM bono_consulta
    MINUS
    SELECT id_bono FROM pagos
)
GROUP BY e.nombre
ORDER BY CANTIDAD_BONOS ASC, MONTO_PERDIDA DESC;


-- =========================================
-- CASO 3: PROYECCIÓN PRESUPUESTARIA
-- =========================================

INSERT INTO CANT_BONOS_PACIENTES_ANNIO
SELECT 
    EXTRACT(YEAR FROM SYSDATE) AS ANNIO_CALCULO,
    p.pac_run,
    p.dv_run,
    FLOOR(MONTHS_BETWEEN(SYSDATE, p.fecha_nacimiento)/12) AS EDAD,
    COUNT(bc.id_bono) AS CANTIDAD_BONOS,
    ROUND(NVL(SUM(bc.costo),0)) AS MONTO_TOTAL_BONOS,
    ss.descripcion AS SISTEMA_SALUD
FROM paciente p
LEFT JOIN bono_consulta bc ON p.pac_run = bc.pac_run
LEFT JOIN salud s ON p.sal_id = s.sal_id
LEFT JOIN sistema_salud ss ON s.tipo_sal_id = ss.tipo_sal_id
GROUP BY 
    p.pac_run, p.dv_run, p.fecha_nacimiento, ss.descripcion
HAVING COUNT(bc.id_bono) <= (
    SELECT ROUND(AVG(cant))
    FROM (
        SELECT COUNT(*) cant
        FROM bono_consulta
        WHERE EXTRACT(YEAR FROM fecha_bono) = EXTRACT(YEAR FROM SYSDATE) - 1
        GROUP BY pac_run
    )
    
)
ORDER BY MONTO_TOTAL_BONOS ASC, EDAD DESC;
/*caso 1*/

CREATE TABLE RECAUDACION_BONOS_MEDICOS (
    "RUT_MEDICO"      VARCHAR2(12),
    "NOMBRE MEDICO"   VARCHAR2(100),
    "TOTAL_RECAUDADO" VARCHAR2(20),
    "UNIDAD_MEDICA"   VARCHAR2(50)
);

INSERT INTO RECAUDACION_BONOS_MEDICOS
SELECT
    TO_CHAR(m.rut_med) || '-' || m.dv_run AS "RUT_MEDICO",

        UPPER(m.pnombre) || ' ' ||
        UPPER(m.apaterno) || ' ' ||
        UPPER(m.amaterno)
        
    AS "NOMBRE MEDICO",

    TO_CHAR(SUM(bc.costo), '$999G999G999','NLS_NUMERIC_CHARACTERS = '',.''') AS "TOTAL_RECAUDADO",

    INITCAP(uc.nombre) AS "UNIDAD_MEDICA"

FROM MEDICO m

JOIN BONO_CONSULTA bc
    ON m.rut_med = bc.rut_med

JOIN UNIDAD_CONSULTA uc
    ON m.uni_id = uc.uni_id

WHERE
    m.car_id NOT IN (100, 500, 600)
    AND EXTRACT(YEAR FROM bc.fecha_bono) = EXTRACT(YEAR FROM SYSDATE) - 1

GROUP BY
    m.rut_med,
    m.dv_run,
    m.pnombre,
    m.snombre,
    m.apaterno,
    m.amaterno,
    uc.nombre

ORDER BY
    SUM(bc.costo) ASC;

/*uso un teclado en ingles asi que no se como colocar tildes*/
SELECT * FROM RECAUDACION_BONOS_MEDICOS;

/*TRUNCATE TABLE RECAUDACION_BONOS_MEDICOS;*/

COMMIT;

/*caso 2*/

SELECT
    UPPER(e.nombre) AS "ESPECIALIDAD MEDICA",

    COUNT(*) AS "CANTIDAD BONOS",

    TO_CHAR(SUM(bc.costo),
            '$999G999G999',
            'NLS_NUMERIC_CHARACTERS = '',.''') AS "MONTO PERDIDA",

    TO_CHAR(MIN(bc.fecha_bono), 'DD-MM-YYYY') AS "FECHA BONO",

    CASE
        WHEN EXTRACT(YEAR FROM MIN(bc.fecha_bono)) >= EXTRACT(YEAR FROM SYSDATE) - 1
        THEN 'COBRABLE'
        ELSE 'INCOBRABLE'
    END AS "ESTADO DE COBRO"

FROM BONO_CONSULTA bc

JOIN MEDICO m
    ON bc.rut_med = m.rut_med

JOIN DET_ESPECIALIDAD_MED dem
    ON m.rut_med = dem.rut_med
    AND bc.esp_id = dem.esp_id

JOIN ESPECIALIDAD_MEDICA e
    ON dem.esp_id = e.esp_id

WHERE bc.id_bono NOT IN (
    SELECT p.id_bono
    FROM PAGOS p
)

GROUP BY
    e.nombre

ORDER BY
    COUNT(*) ASC,
    SUM(bc.costo) DESC;
    
COMMIT;

/*caso 3*/

INSERT INTO CANT_BONOS_PACIENTES_ANNIO
SELECT
    /*EXTRACT(YEAR FROM SYSDATE)*/ 2026 AS "ANNIO_CALCULO", /*cambie los sysdate por 2026 para que sean mas similares al ejemplo por que en la base de datos salen fechas que aun no ocurren como una que vi que decia octubre de 2026*/

    p.pac_run AS "PAC_RUN",
    
    p.dv_run AS "DV_RUN",

    TRUNC(MONTHS_BETWEEN(SYSDATE, p.fecha_nacimiento) / 12) AS "EDAD",

    COUNT(b.id_bono) AS "CANTIDAD_BONOS",

    TO_CHAR(NVL(SUM(b.costo), 0)) AS "MONTO_TOTAL_BONOS",

    UPPER(ss.descripcion) AS "SISTEMA_SALUD"

FROM PACIENTE p

LEFT JOIN BONO_CONSULTA b
    ON p.pac_run = b.pac_run
    AND EXTRACT(YEAR FROM b.fecha_bono) = /*EXTRACT(YEAR FROM SYSDATE)*/2026

LEFT JOIN SALUD s
    ON p.sal_id = s.sal_id
    
LEFT JOIN SISTEMA_SALUD ss
    ON s.tipo_sal_id = ss.tipo_sal_id

WHERE NVL(
        (SELECT COUNT(*)
         FROM BONO_CONSULTA b2
         WHERE b2.pac_run = p.pac_run
         AND EXTRACT(YEAR FROM b2.fecha_bono) = /*EXTRACT(YEAR FROM SYSDATE)*/ 2026
        ), 0
      )
      <= (
        SELECT ROUND(AVG(cant_bonos))
        FROM (
            SELECT COUNT(*) cant_bonos
            FROM BONO_CONSULTA
            WHERE EXTRACT(YEAR FROM fecha_bono) = /*EXTRACT(YEAR FROM SYSDATE)*/2025
            GROUP BY pac_run
        )
      )
      AND ss.descripcion IN ('FONASA', 'Fuerzas Armadas') /*esto es para que sea igual que en el ejemplo pero el ejercicio no nos pide hacer esto asi que si quiere que salgan los particulares quitelo*/

GROUP BY
    p.pac_run,
    p.dv_run,
    p.fecha_nacimiento,
    ss.descripcion

ORDER BY
    SUM(b.costo) ASC NULLS FIRST, /*en el ejemplo no esta ordenado por el monto total de bonos (valor total de dinero), es por la cantidad de bonos (numero de bonos), aqui decidi guiarme por lo escrito*/
    TRUNC(MONTHS_BETWEEN(SYSDATE, p.fecha_nacimiento) / 12) DESC; /*voy a dejar siempre la edad actual, para tener la edad igual que en el ejemplo hay que colocar los mismos dias y mes que este pero el año debe ser 2026*/

COMMIT;
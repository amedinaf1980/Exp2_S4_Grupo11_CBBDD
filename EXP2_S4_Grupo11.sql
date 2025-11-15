-- ********************************************************************************************************
-- CASO 1 *************************************************************************************************

SELECT
    -- Nombre completo concatenado
    T.NOMBRE || ' ' || T.APPATERNO || ' ' || T.APMATERNO AS "Nombre Completo Trabajador",

    -- Formato de RUT con DV
    LPAD(TO_CHAR(T.NUMRUT, 'FM99G999G999') || '-' || T.DVRUT, 12) AS "RUT Trabajador",

    -- Tipo de trabajador (categoría)
    TT.DESC_CATEGORIA AS "Tipo Trabajador",

    -- Ciudad en mayúsculas
    UPPER(C.NOMBRE_CIUDAD) AS "Ciudad Trabajador",

    -- Sueldo base con formato monetario
    LPAD('$' || TO_CHAR(T.SUELDO_BASE, 'FM999G999G999'), 12) AS "Sueldo Base"
FROM
    TRABAJADOR T
    JOIN TIPO_TRABAJADOR TT ON T.ID_CATEGORIA_T = TT.ID_CATEGORIA
    JOIN COMUNA_CIUDAD C ON T.ID_CIUDAD = C.ID_CIUDAD
WHERE
    -- Filtrar trabajadores con sueldo dentro del rango requerido
    T.SUELDO_BASE BETWEEN 650000 AND 3000000
ORDER BY
    -- Ordenar por ciudad descendente y sueldo ascendente
    C.NOMBRE_CIUDAD DESC,
    T.SUELDO_BASE ASC;

    

-- ********************************************************************************************************
-- CASO 2 *************************************************************************************************

SELECT
    TO_CHAR(e.numrut, '99g999g999', 'NLS_NUMERIC_CHARACTERS=,.') || '-' || e.dvrut AS "RUT Trabajador",
    INITCAP(e.nombre) || ' ' || e.appaterno AS "Nombre Trabajador",
    COUNT(*) AS "Total Tickets",
    TO_CHAR(SUM(t.monto_ticket), '$99g999g999', 'NLS_NUMERIC_CHARACTERS=,.') AS "Total Vendido",
    TO_CHAR(SUM(ct.valor_comision), '$99g999g999', 'NLS_NUMERIC_CHARACTERS=,.') AS "Comisión Total",
    tt.desc_categoria AS "Tipo Trabajador",
    UPPER(c.nombre_ciudad) AS "Ciudad Trabajador"
FROM 
    trabajador e 
JOIN -- Union con tabla tickets_concierto
    tickets_concierto t ON e.numrut = t.numrut_t
JOIN -- Union con tabla comuna_ciudad
    comuna_ciudad c ON e.id_ciudad = c.id_ciudad
JOIN -- Union con tabla tipo_trabajador
    tipo_trabajador tt ON e.id_categoria_t = tt.id_categoria
JOIN -- Union con tabla comisiones_ticket
    comisiones_ticket ct ON t.nro_ticket = ct.nro_ticket
WHERE 
    -- Filtrado de trabajadores donde su categoría sea 'CAJERO'
    -- seleccionamos el id de la categoría haciendo un select buscando 
    -- la descripción de la categoría que coincida con CATEGORIA
    -- esto se hace para que aunque se cambien los ID de las categoría de la
    -- tabla tipo_trabajador la consulta siga siendo consistente
    e.id_categoria_t = (
        SELECT id_categoria 
        FROM tipo_trabajador 
        WHERE desc_categoria = 'CAJERO'
    )
GROUP BY
    e.numrut, e.nombre, e.appaterno, tt.desc_categoria, c.nombre_ciudad, e.dvrut
ORDER BY 
    -- Ordena de forma descendente por la suma del total vendido
    SUM(t.monto_ticket) DESC;


-- ********************************************************************************************************
-- CASO 3 *************************************************************************************************

SELECT 
    -- Formateo del RUT del trabajador con separadores de miles
    TO_CHAR(T.NUMRUT, '99g999g999', 'NLS_NUMERIC_CHARACTERS=,.') AS "RUT Trabajador",

    -- Nombre completo con formato capitalizado
    INITCAP(T.NOMBRE || ' ' || T.APPATERNO) AS "Trabajador Nombre",

    -- Año exacto de ingreso al trabajo (extraído desde la fecha completa)
    EXTRACT(YEAR FROM T.FECING) AS "Año Ingreso",

    -- Cálculo de antigüedad en años basado en la fecha de hoy
    TRUNC((SYSDATE - T.FECING) / 365) AS "Años Antigüedad",

    -- Conteo total de cargas familiares asociadas al trabajador
    COUNT(AF.NUMRUT_CARGA) AS "Num. Cargas Familiares",

    -- Nombre de la Isapre alineado y capitalizado según formato solicitado
    LPAD(UPPER(I.NOMBRE_ISAPRE), 15) AS "Nombre Isapre",

    -- Conversion del sueldo base al formato monetario requerido
    TO_CHAR(T.SUELDO_BASE, '$99g999g999', 'NLS_NUMERIC_CHARACTERS=,.') AS "Sueldo Base",

    -- Cálculo del bono adicional solo si el trabajador pertenece a FONASA
    CASE
        WHEN I.NOMBRE_ISAPRE = 'FONASA' 
            THEN TO_CHAR(T.SUELDO_BASE * 0.01, '$99g999g999', 'NLS_NUMERIC_CHARACTERS=,.')
        -- Si no es FONASA, no recibe bono extra
        ELSE LPAD('0', 12)
    END AS "Bono Fonasa",

    -- Bono por antigüedad según reglas: 10% hasta 10 años, 15% desde 11 años
    CASE
        WHEN TRUNC((SYSDATE - T.FECING) / 365) <= 10 
            THEN TO_CHAR(T.SUELDO_BASE * 0.10, '$99g999g999', 'NLS_NUMERIC_CHARACTERS=,.')
        WHEN TRUNC((SYSDATE - T.FECING) / 365) >= 11
            THEN TO_CHAR(T.SUELDO_BASE * 0.15, '$99g999g999', 'NLS_NUMERIC_CHARACTERS=,.')
    END AS "Bono Antigüedad",

    -- Nombre de la AFP del trabajador
    INITCAP(A.NOMBRE_AFP) AS "Nombre AFP",

    -- Estado civil del trabajador en formato mayúsculas
    UPPER(ECD.DESC_ESTCIVIL) AS "Estado Civil"

FROM TRABAJADOR T

-- Relación con cargas familiares (puede no tener, por eso LEFT JOIN)
LEFT JOIN ASIGNACION_FAMILIAR AF 
    ON T.NUMRUT = AF.NUMRUT_T

-- Joins de tablas para obtener Isapre, AFP y estado civil actual
JOIN ISAPRE I USING (COD_ISAPRE)
JOIN AFP A USING (COD_AFP)
JOIN EST_CIVIL EC ON T.NUMRUT = EC.NUMRUT_T
JOIN ESTADO_CIVIL ECD ON EC.ID_ESTCIVIL_EST = ECD.ID_ESTCIVIL

WHERE 
    -- Filtrar estado civil vigente sin fecha término o posterior a hoy
    EC.FECTER_ESTCIVIL IS NULL 
    OR EC.FECTER_ESTCIVIL > SYSDATE

GROUP BY
    -- Columnas necesarias para las funciones de grupo utilizadas
    T.NUMRUT, T.NOMBRE, T.APPATERNO, T.FECING,
    I.NOMBRE_ISAPRE, T.SUELDO_BASE, A.NOMBRE_AFP, ECD.DESC_ESTCIVIL

ORDER BY 
    -- Orden ascendente por rut del trabajador
    T.NUMRUT ASC;
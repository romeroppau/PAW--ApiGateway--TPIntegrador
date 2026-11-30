-- Semilla 014 · configuración de prueba (solo local, CI y dev: las semillas nunca se cargan en producción)
-- Se atiende todos los días: las pruebas cargan turnos para "mañana", que según el día en que se corran
-- puede caer en domingo. En producción, sin esta fila, vale el valor por defecto: de lunes a sábado
-- (Configuración → Días que se atiende; DECISIONES.md, sección 1).

INSERT INTO configuracion (clave, valor, actualizado_en, actualizado_por)
VALUES ('dias_atencion', '1,2,3,4,5,6,7', UTC_TIMESTAMP() - INTERVAL 3 HOUR, 101)
ON DUPLICATE KEY UPDATE valor = VALUES(valor), actualizado_en = VALUES(actualizado_en), actualizado_por = VALUES(actualizado_por);

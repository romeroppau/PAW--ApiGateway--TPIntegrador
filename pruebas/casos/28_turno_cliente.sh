# shellcheck shell=bash
# Devolución del 29/11: el cliente pide su turno desde la página (DECISIONES.md, sección 1).
#   1.3 Horarios libres: GET /api/pacientes/turnos/disponibles, con la duración de los motivos elegidos;
#       cada 15 minutos y también cuando termina cada turno (el hueco de un turno cancelado se ofrece).
#   1.4 El cliente carga su turno: solo para sus mascotas, sin el chequeo de adopción, de 1 hora a 60 días
#       adelante y sin pisar otro turno.
#   1.5 El cliente cancela su turno hasta las horas antes de Configuración (horas_cancelar_turno).
#   1.6 A la veterinaria le llega por la campana el turno que pidió o canceló el cliente.
#   La rescatista pide, ve y cancela los turnos de los animales que tiene a cargo, igual que el cliente.
# Contrato: Pacientes docs/api/contrato-mascotas-turnos.md.
es_entorno_de_prueba || return 0

DIA_TC=$(date -u -d '-3 hours +20 days' +%Y-%m-%d)
LEJOS_TC=$(date -u -d '-3 hours +61 days' +%Y-%m-%d)
id_tc() { printf '%s' "$RESPUESTA" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2; }
# no_esperar "DESCRIPCIÓN" TEXTO: el último pedido dio 200 y NO trae el texto.
no_esperar() {
  TOTAL=$((TOTAL + 1))
  if [ "$CODIGO" = 200 ] && ! printf '%s' "$RESPUESTA" | grep -qF -- "$2"; then
    echo "  ok     $1"
  else
    FALLAS=$((FALLAS + 1)); echo "  FALLA  $1"; echo "         no esperaba \"$2\", llegó $CODIGO: $(printf '%s' "$RESPUESTA" | head -c 200)"
  fi
}
turno_tc() { # MASCOTA HORA
  pedir POST /api/pacientes/turnos "{\"mascota_id\":$1,\"fecha\":\"$DIA_TC\",\"hora\":\"$2\",\"motivo\":\"CONSULTA\"}"
}

# --- Tres consultas seguidas (20 minutos cada una) y se cancela la del medio ---
iniciar_sesion vet@prueba.huellavet 'Vet-Prueba-2026'
turno_tc 101 10:00; T1_TC=$(id_tc)
turno_tc 102 10:20; T2_TC=$(id_tc)
turno_tc 103 10:40; T3_TC=$(id_tc)
esperar "La veterinaria carga tres consultas seguidas (10:00, 10:20 y 10:40)" 201 '"hora":"10:40"'
pedir POST "/api/pacientes/turnos/${T2_TC:-0}/cancelar"
esperar "  y cancela la del medio" 200 '"estado":"CANCELADO"'

# --- Lo que ve el cliente ---
iniciar_sesion cliente@prueba.huellavet 'Cliente-Prueba-2026'
pedir GET "/api/pacientes/turnos/disponibles?desde=$DIA_TC&dias=1&motivos=CONSULTA"
esperar "El cliente ve el hueco del turno cancelado (10:20), aunque no caiga en los 15 minutos" 200 '"hora":"10:20"'
esperar "  con la duración de lo que eligió" 200 '"duracion":20'
esperar "  y el precio de cada horario" 200 '"precio":{"base":'
no_esperar "  y no ofrece las 10:15 (pisaría la consulta de las 10:00)" '"hora":"10:15"'
no_esperar "  ni las 10:30 (pisaría la de las 10:40)" '"hora":"10:30"'
pedir GET "/api/pacientes/turnos/disponibles?desde=$DIA_TC&dias=1&motivos=CASTRACION"
esperar "Para una castración (60 minutos) dura 60" 200 '"duracion":60'
no_esperar "  y el hueco de 20 minutos no aparece" '"hora":"10:20"'
esperar "  pero sí las 11:00, después de la última consulta" 200 '"hora":"11:00"'
pedir GET "/api/pacientes/turnos/disponibles?desde=$DIA_TC&dias=1&motivos=VACUNACION,VACUNACION,CONTROL"
esperar "Dos vacunas y un control duran la suma (50 minutos)" 200 '"duracion":50'
pedir GET "/api/pacientes/turnos/disponibles?desde=$DIA_TC&dias=3&motivos=CONSULTA"
esperar "Se piden varios días y dice desde cuándo seguir" 200 '"siguiente":"'
pedir GET "/api/pacientes/turnos/disponibles?desde=$LEJOS_TC&motivos=CONSULTA"
esperar "El cliente no ve más allá de 60 días" 400 '"desde"'
pedir GET "/api/pacientes/turnos/disponibles?desde=$DIA_TC&motivos=PELUQUERIA"
esperar "Un motivo que no existe da 400" 400 '"motivos"'
pedir GET "/api/pacientes/turnos/disponibles?desde=$DIA_TC"
esperar "  y sin motivos, también" 400 '"motivos"'

# --- 1.4: el cliente carga su turno ---
turno_cliente_tc() { # MASCOTA FECHA HORA MOTIVO
  pedir POST /api/pacientes/turnos "{\"mascota_id\":$1,\"fecha\":\"$2\",\"hora\":\"$3\",\"motivo\":\"$4\"}"
}
turno_cliente_tc 101 "$DIA_TC" 11:00 CONSULTA
esperar "El cliente saca un turno para su mascota a las 11:00 (justo cuando termina el de las 10:40)" 201 '"estado":"PROGRAMADO"'
TC_CLIENTE=$(id_tc)
pedir GET "/api/pacientes/turnos/disponibles?desde=$DIA_TC&dias=1&motivos=CONSULTA"
no_esperar "  y ese horario deja de estar libre" '"hora":"11:00"'
esperar "  pero sí el siguiente, cuando termina su consulta (11:20)" 200 '"hora":"11:20"'
turno_cliente_tc 102 "$DIA_TC" 11:00 CONSULTA
esperar "Otro turno a la misma hora: el horario ya no está libre" 409 'Ese horario ya no está libre: elegí otro'
turno_cliente_tc 102 "$DIA_TC" 11:10 CONSULTA
esperar "  y uno que lo pisa, tampoco (sin contar de quién es)" 409 'Ese horario ya no está libre: elegí otro'
turno_cliente_tc 103 "$DIA_TC" 12:00 CONSULTA
esperar "Para una mascota ajena, 404" 404
turno_cliente_tc 102 "$DIA_TC" 12:00 CHEQUEO_ADOPCION
esperar "El chequeo de adopción lo carga la veterinaria (400)" 400 'El chequeo de adopción lo carga la veterinaria'
turno_cliente_tc 102 "$LEJOS_TC" 12:00 CONSULTA
esperar "Más de 60 días adelante, 400" 400 'Podés pedir turno hasta 60 días adelante'

iniciar_sesion vet@prueba.huellavet 'Vet-Prueba-2026'
pedir GET "/api/pacientes/turnos?fecha=$DIA_TC"
esperar "La veterinaria ve en su agenda el turno que sacó el cliente" 200 "\"id\":${TC_CLIENTE:-0},\"fecha\":\"$DIA_TC\",\"hora\":\"11:00\""
pedir GET /api/notificaciones
esperar "  y le llega el aviso por la campana" 200 'Sofía Benítez pidió turno para Firulais el '

# --- 1.5: el cliente cancela su turno ---
iniciar_sesion cliente2@prueba.huellavet 'Cliente-Prueba-2026'
pedir POST "/api/pacientes/turnos/${TC_CLIENTE:-0}/cancelar"
esperar "Otro cliente no puede cancelarlo (404)" 404
iniciar_sesion cliente@prueba.huellavet 'Cliente-Prueba-2026'
pedir POST "/api/pacientes/turnos/${TC_CLIENTE:-0}/cancelar"
esperar "El dueño lo cancela (faltan 20 días)" 200 '"estado":"CANCELADO"'
pedir GET "/api/pacientes/turnos/disponibles?desde=$DIA_TC&dias=1&motivos=CONSULTA"
esperar "  y el horario vuelve a estar libre" 200 '"hora":"11:00"'
pedir POST "/api/pacientes/turnos/${TC_CLIENTE:-0}/cancelar"
esperar "  y no se cancela dos veces (409)" 409
iniciar_sesion vet@prueba.huellavet 'Vet-Prueba-2026'
pedir GET /api/notificaciones
esperar "A la veterinaria le llega que el cliente lo canceló" 200 'Sofía Benítez canceló el turno de Firulais del '

# Con 72 horas para cancelar, un turno de mañana ya no se cancela desde la página.
MANIANA_TC=$(date -u -d '-3 hours +1 day' +%Y-%m-%d)
iniciar_sesion vet@prueba.huellavet 'Vet-Prueba-2026'
pedir PUT /api/configuracion '{"valores":{"horas_cancelar_turno":72}}'
esperar "La veterinaria pide 72 horas para cancelar" 200 '"clave":"horas_cancelar_turno"'
iniciar_sesion cliente@prueba.huellavet 'Cliente-Prueba-2026'
turno_cliente_tc 101 "$MANIANA_TC" 12:00 CONSULTA
esperar "El cliente saca un turno para mañana" 201 '"hora":"12:00"'
TC_MANIANA=$(id_tc)
pedir POST "/api/pacientes/turnos/${TC_MANIANA:-0}/cancelar"
esperar "  y ya no lo puede cancelar desde la página" 409 'Falta menos de 72 horas para el turno: para cancelarlo, avisale a la veterinaria por WhatsApp'
iniciar_sesion vet@prueba.huellavet 'Vet-Prueba-2026'
pedir POST "/api/pacientes/turnos/${TC_MANIANA:-0}/cancelar"
esperar "  la veterinaria sí lo cancela" 200 '"estado":"CANCELADO"'
pedir PUT /api/configuracion '{"valores":{"horas_cancelar_turno":3}}'
esperar "  y vuelve a 3 horas" 200 '"clave":"horas_cancelar_turno"'

iniciar_sesion vet@prueba.huellavet 'Vet-Prueba-2026'
pedir GET "/api/pacientes/turnos/disponibles?desde=$LEJOS_TC&dias=1&motivos=CONSULTA"
esperar "La veterinaria sí ve más allá de 60 días" 200 '"dias":['

# --- Configuración → Días que se atiende: ese día no se da turno (ni el cliente ni la agenda) ---
DIA_SEMANA_TC=$(date -d "$DIA_TC" +%u)
OTROS_DIAS_TC=$(for d in 1 2 3 4 5 6 7; do [ "$d" != "$DIA_SEMANA_TC" ] && printf '%s,' "$d"; done | sed 's/,$//')
pedir PUT /api/configuracion "{\"valores\":{\"dias_atencion\":\"$OTROS_DIAS_TC\"}}"
esperar "La veterinaria deja de atender el día de la semana de la prueba" 200 "\"valor\":\"$OTROS_DIAS_TC\""
pedir POST /api/pacientes/turnos "{\"mascota_id\":101,\"fecha\":\"$DIA_TC\",\"hora\":\"11:00\",\"motivo\":\"CONSULTA\"}"
esperar "  la agenda no deja cargar un turno ese día" 400 'Ese día no se atiende'
iniciar_sesion cliente@prueba.huellavet 'Cliente-Prueba-2026'
pedir GET "/api/pacientes/turnos/disponibles?desde=$DIA_TC&dias=1&motivos=CONSULTA"
esperar "  y el cliente no ve ese día" 200 '"dias":[]'
iniciar_sesion vet@prueba.huellavet 'Vet-Prueba-2026'
pedir PUT /api/configuracion '{"valores":{"dias_atencion":"1,2,3,4,5,6,7"}}'
esperar "  y vuelve a atender todos los días (como en las semillas)" 200 '"valor":"1,2,3,4,5,6,7"'
pedir POST "/api/pacientes/turnos/${T1_TC:-0}/cancelar"
pedir POST "/api/pacientes/turnos/${T3_TC:-0}/cancelar"
esperar "Se cancelan las consultas de la prueba" 200 '"estado":"CANCELADO"'
cerrar_sesion

# --- La rescatista también pide turno por la web, para los animales que tiene a cargo ---
iniciar_sesion rescatista@prueba.huellavet 'Rescatista-Prueba-2026'
pedir GET "/api/pacientes/turnos/disponibles?desde=$DIA_TC&dias=1&motivos=CONSULTA"
esperar "La rescatista ve los horarios libres" 200 '"duracion":20'
pedir POST /api/pacientes/mascotas '{"nombre":"Rescatado del turno","especie":"PERRO"}'
esperar "  carga un animal rescatado" 201 '"duenio":{"id":104'
M_RESC=$(id_tc)
pedir GET "/api/pacientes/mascotas/${M_RESC:-0}/calendario-sanitario"
esperar "  lee su calendario sanitario, para elegir las vacunas" 200 '"nombre":"Rescatado del turno"'
pedir POST "/api/pacientes/mascotas/${M_RESC:-0}/calendario-sanitario" '{"plan_sanitario_id":1,"fecha_programada":"'"$DIA_TC"'"}'
esperar "  pero no lo edita (403)" 403
pedir POST /api/pacientes/turnos "{\"mascota_id\":101,\"fecha\":\"$DIA_TC\",\"hora\":\"12:00\",\"motivo\":\"CONSULTA\"}"
esperar "  no pide turno para la mascota de un cliente (404)" 404
pedir POST /api/pacientes/turnos "{\"mascota_id\":${M_RESC:-0},\"fecha\":\"$DIA_TC\",\"hora\":\"12:00\",\"motivo\":\"CONSULTA\"}"
esperar "  pide un turno para su animal" 201 '"estado":"PROGRAMADO"'
T_RESC=$(id_tc)
pedir GET /api/pacientes/turnos
esperar "  y lo ve en Mis turnos" 200 "\"id\":${T_RESC:-0},"
pedir POST "/api/pacientes/turnos/${T_RESC:-0}/cancelar"
esperar "  y lo cancela" 200 '"estado":"CANCELADO"'
pedir DELETE "/api/pacientes/mascotas/${M_RESC:-0}"
cerrar_sesion

pedir GET "/api/pacientes/turnos/disponibles?desde=$DIA_TC&motivos=CONSULTA"
esperar "Sin sesión, 401" 401

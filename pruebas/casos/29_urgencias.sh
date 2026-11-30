# shellcheck shell=bash
# Devolución del 29/11 (DECISIONES.md, sección 2): urgencias y el dueño sin cuenta.
#   - POST /api/pacientes/urgencias: un turno de motivo Urgencia ya en atención y su consulta; sin fecha
#     ni hora, ahora; nunca en el futuro (sí antes). Una urgencia no se carga como turno común.
#   - POST /api/clientes (Backend): el dueño sin cuenta queda sin activar (no inicia sesión) hasta que se
#     registra con el mismo mail y el mismo teléfono, con el código por WhatsApp a ese teléfono.
es_entorno_de_prueba || return 0

HOY_UR=$(date -u -d '-3 hours' +%Y-%m-%d)
AYER_UR=$(date -u -d '-3 hours -1 day' +%Y-%m-%d)
MANIANA_UR=$(date -u -d '-3 hours +1 day' +%Y-%m-%d)
SUFIJO_UR=$(date +%s)
MAIL_UR="juan-urgencia-$SUFIJO_UR@prueba.huellavet"
TEL_UR="23235$(printf '%05d' $((SUFIJO_UR % 100000)))"
codigo_ur() { printf '%s' "$RESPUESTA" | grep -o '"codigo":"[0-9]*"' | cut -d'"' -f4; }
consulta_ur() { printf '%s' "$RESPUESTA" | grep -o '"consulta":{"id":[0-9]*' | grep -o '[0-9]*$'; }

iniciar_sesion vet@prueba.huellavet 'Vet-Prueba-2026'

# --- Urgencia de una mascota cargada, ahora ---
pedir POST /api/pacientes/urgencias '{"mascota_id":101}'
esperar "La veterinaria carga una urgencia de Firulais, sin fecha ni hora (ahora)" 201 '"consulta":{"id":'
esperar "  queda en atención" 201 '"estado":"EN_ATENCION"'
esperar "  con el motivo Urgencia" 201 '"motivos":[{"motivo":"URGENCIA","evento_sanitario":null}]'
CONSULTA_UR=$(consulta_ur)
pedir GET "/api/pacientes/consultas/${CONSULTA_UR:-0}"
esperar "  y su consulta está abierta" 200 '"estado":"ABIERTA"'
esperar "  sin descuento de promoción" 200 '"descuento":null'

pedir POST /api/pacientes/urgencias "{\"mascota_id\":101,\"fecha\":\"$MANIANA_UR\"}"
esperar "Una urgencia en el futuro, no" 400 'La fecha no puede ser futura'
pedir POST /api/pacientes/urgencias '{"mascota_id":999999}'
esperar "Una mascota que no existe, 400" 400 '"mascota_id"'
pedir POST /api/pacientes/turnos "{\"mascota_id\":101,\"fecha\":\"$MANIANA_UR\",\"hora\":\"10:00\",\"motivo\":\"URGENCIA\"}"
esperar "Una urgencia no se carga como turno común" 400 'Una urgencia no se carga como turno'

# --- Mascota y dueño nuevos (sin cuenta), una urgencia de ayer que no se había cargado ---
pedir POST /api/clientes "{\"nombre\":\"Juan Urgencia\",\"email\":\"$MAIL_UR\",\"telefono\":\"$TEL_UR\"}"
esperar "La veterinaria carga al dueño sin cuenta" 201 '"sin_activar":true'
DUENIO_UR=$(printf '%s' "$RESPUESTA" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)
pedir POST /api/clientes "{\"nombre\":\"Otro\",\"email\":\"$MAIL_UR\",\"telefono\":\"$TEL_UR\"}"
esperar "  con un mail que ya tiene cuenta, 409 con esa cuenta" 409 "\"cliente\":{\"id\":${DUENIO_UR:-0},"
pedir POST /api/pacientes/urgencias "{\"duenio_id\":${DUENIO_UR:-0},\"mascota\":{\"nombre\":\"Toby\",\"especie\":\"PERRO\"},\"fecha\":\"$AYER_UR\",\"hora\":\"23:30\"}"
esperar "Urgencia de una mascota nueva, ayer a la noche (un domingo o fuera de horario también)" 201 '"nombre":"Toby"'
esperar "  con la fecha y la hora que se cargaron" 201 "\"fecha\":\"$AYER_UR\",\"hora\":\"23:30\""
pedir GET "/api/clientes?buscar=$MAIL_UR"
esperar "En Clientes aparece sin activar" 200 '"sin_activar":true'
pedir POST /api/pacientes/urgencias '{"duenio_id":101,"mascota":{"nombre":"Nadie","especie":"PERRO"}}'
esperar "El dueño tiene que ser un cliente (la veterinaria no)" 400 '"duenio_id"'
cerrar_sesion

# --- Sin activar no se inicia sesión; se activa registrándose con el mismo mail y teléfono ---
pedir POST /api/auth/login "{\"email\":\"$MAIL_UR\",\"password\":\"Clave-Segura-2026\"}"
esperar "Sin activar, no se puede iniciar sesión" 401
pedir POST /api/auth/registro/codigo "{\"telefono\":\"2323999888\"}"
COD_OTRO=$(codigo_ur)
pedir POST /api/auth/registro/cliente "{\"nombre\":\"Juan\",\"email\":\"$MAIL_UR\",\"password\":\"Clave-Segura-2026\",\"telefono\":\"2323999888\",\"codigo\":\"$COD_OTRO\"}"
esperar "Con otro teléfono no se activa, y no dice nada más" 409 '"error":"Ese mail ya está registrado en la veterinaria: consultá con ellos"'
pedir POST /api/auth/registro/codigo "{\"telefono\":\"$TEL_UR\",\"nombre\":\"Juan\"}"
COD_UR=$(codigo_ur)
pedir POST /api/auth/registro/cliente "{\"nombre\":\"Juan Pérez\",\"email\":\"$MAIL_UR\",\"password\":\"Clave-Segura-2026\",\"telefono\":\"$TEL_UR\",\"codigo\":\"000000\"}"
esperar "Con un código equivocado, tampoco" 400 '"codigo"'
pedir POST /api/auth/registro/cliente "{\"nombre\":\"Juan Pérez\",\"email\":\"$MAIL_UR\",\"password\":\"Clave-Segura-2026\",\"telefono\":\"$TEL_UR\",\"codigo\":\"$COD_UR\"}"
esperar "Con el mismo teléfono y su código, la cuenta se activa (con el nombre que eligió)" 201 '"activada":true'
pedir POST /api/auth/login "{\"email\":\"$MAIL_UR\",\"password\":\"Clave-Segura-2026\"}"
esperar "Ahora sí inicia sesión" 200 '"nombre":"Juan Pérez"'
iniciar_sesion "$MAIL_UR" 'Clave-Segura-2026'
pedir GET /api/pacientes/mascotas
esperar "  y ve a la mascota que cargó la veterinaria" 200 '"nombre":"Toby"'
cerrar_sesion

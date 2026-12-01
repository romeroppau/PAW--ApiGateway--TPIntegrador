# Decisiones de HuellaVet

Las reglas que decidimos como grupo y por qué. Las pidió el profesor en la devolución de la entrega final
(29/11/2026): «Decisiones que conviene dejar escritas en la documentación». Cada módulo las implementa
como dice acá. **Si una decisión cambia o se toma una nueva mientras se programa, se cambia también acá**, en
el mismo PR.

Índice:
1. [Turnos](#1-turnos)
2. [Atención: solo los turnos del día y urgencias](#2-atención-solo-los-turnos-del-día-y-urgencias)
3. [Reseñas](#3-reseñas)
4. [Máximo de stock](#4-máximo-de-stock)
5. [Cuenta bloqueada por intentos fallidos](#5-cuenta-bloqueada-por-intentos-fallidos)
6. [Sin permiso (403) y sin sesión (401)](#6-sin-permiso-403-y-sin-sesión-401)
7. [Lo que el motor de recomendaciones no hace](#7-lo-que-el-motor-de-recomendaciones-no-hace)

---

## 1. Turnos

### El cliente saca su turno
- **Los turnos se piden solo por la web**, ya no por WhatsApp. El botón **«Pedir turno»** de la portada lleva
  a la página de pedir turno; sin sesión, primero al login (o al registro) y, al entrar, a esa página.
- **La rescatista también pide turno por la web**, para los animales que tiene a cargo, con las mismas reglas
  que el cliente (todo lo de esta sección vale igual para ella): los ve en «Mis turnos» y los cancela.
  Puede leer el calendario sanitario de esos animales para elegir las vacunas, pero no editarlo; el
  historial clínico sigue siendo solo del cliente y de la veterinaria (sección 6).
- El cliente pide el turno desde su panel (**Turnos → Pedir turno**): elige su mascota, uno o más motivos,
  **primero el día** (en un calendario) y después uno de los horarios libres de ese día. También puede tocar
  **«Ver los turnos más próximos»** y elegir entre los días que tienen lugar desde hoy. Si el día elegido no
  se atiende o ya no le queda lugar, la pantalla lo dice.
- **No hace falta que la veterinaria lo apruebe**: el turno queda **Programado**, como cualquier turno que
  todavía no se atendió, y a la veterinaria le llega un aviso por la campana. Al confirmar, la pantalla
  muestra el detalle del turno con ese estado.
- El cliente **no elige el chequeo de adopción** (ese turno lo sigue cargando la veterinaria) **ni una
  urgencia** (la carga la veterinaria al atenderla: sección 2).
- **Vacunación y desparasitación**: el cliente solo puede elegir lo que el calendario sanitario de su mascota
  tiene sin dar, con la misma regla que la agenda de la veterinaria. Si la mascota todavía no tiene
  calendario, ve «La veterinaria todavía no cargó el calendario: pedí una consulta general».
- **Días y horarios**: solo los que configuró la veterinaria. En **Configuración → Turnos** están el horario
  de atención (una o dos franjas) y los **días que se atiende** (por defecto, de lunes a sábado). Los otros
  días no aparecen para pedir turno y la agenda no deja cargar ni reprogramar un turno en ellos; los turnos
  ya dados no cambian. La portada y «Contactanos» muestran esos días y ese horario.
- **Anticipación**: como mínimo **1 hora antes** y como máximo **60 días adelante**. La veterinaria, desde
  la agenda, puede cargar turnos desde la hora actual y hasta un año adelante.
- No hay límite de turnos programados por mascota.

### Cuánto dura cada turno
Cada motivo ocupa un tiempo, que la veterinaria cambia en **Configuración → Turnos**. Los valores por defecto:

| Motivo | Duración |
|---|---|
| Consulta general | 20 minutos |
| Chequeo de adopción | 20 minutos |
| Control / seguimiento | 20 minutos |
| Vacunación | 15 minutos |
| Desparasitación | 15 minutos |
| Castración | 60 minutos |
| Cirugía | 90 minutos |
| Urgencia | 30 minutos |

- Un turno con **varios motivos dura la suma**: vacunación y control son 35 minutos.
- **Dos turnos no se pueden superponer.** La regla vale igual para el cliente y para la veterinaria: si no,
  la agenda de la veterinaria podría tener turnos que pisan los que el cliente no puede sacar.
- Los horarios que ve el cliente se calculan **con la duración de los motivos que eligió**, cada vez que abre
  la pantalla (si un turno se cancela, su lugar aparece libre enseguida). Se ofrecen **cada 15 minutos y
  también a la hora en que termina cada turno**: un turno cancelado entre dos consultas de 20 minutos deja
  libre de 13:20 a 13:40, y ni las 13:15 ni las 13:30 entrarían. Solo aparecen los horarios donde el turno
  entero entra dentro del horario de atención (antes del cierre de su franja) sin pisar otro: si eligió una
  castración (60 minutos), ese hueco de 20 minutos no aparece.
- La pantalla muestra los horarios libres del día como botones. Si el cliente cambia los motivos, los
  horarios se vuelven a calcular con la duración nueva y el horario que había elegido se borra: el turno
  que se guarda siempre tiene los motivos con los que se calcularon sus horarios.
- **Cambiar una duración afecta solo a los turnos nuevos**: los que ya se sacaron no se mueven.
- Cada duración va de 5 a 240 minutos. No hay sobreturnos: si hay que atender a alguien sin
  lugar en la agenda, es una urgencia (sección 2).

### Cancelar y reprogramar
- El cliente puede **cancelar** su turno hasta **3 horas antes** (se cambia en Configuración, de 0 a 72
  horas). Más tarde,
  tiene que avisar por WhatsApp: la veterinaria lo cancela o, si no vino, lo marca ausente.
- El **chequeo de adopción** no lo cancela el cliente: está atado a la adopción, así que lo cancela la
  veterinaria (el cliente le escribe por WhatsApp).
- Al cancelar, el turno queda **Cancelado**, el horario se libera y a la veterinaria le llega un aviso por la
  campana. Si era una vacuna, sigue pendiente en el calendario.
- **El cliente no reprograma**: cancela y pide otro. Reprogramar y cancelar cualquier turno lo hace la
  veterinaria, con las mismas reglas de duración.
- Al reprogramar, el precio se vuelve a calcular con la franja nueva: si la nueva no tiene promoción, el
  turno pierde el descuento.

## 2. Atención: solo los turnos del día y urgencias

- **Solo se atienden los turnos de hoy.** Un turno de hoy se puede atender a cualquier hora del día (la
  atención se atrasa o se adelanta), pero no se puede atender hoy un turno de otro día.
- **Por qué:** la agenda, los reportes (turnos atendidos, ocupación por franja, qué promocionar), el historial
  clínico y la factura tienen que quedar con la fecha real de la atención.
- Si el cliente viene otro día, la veterinaria **reprograma el turno para hoy** y lo atiende.

### Urgencias
- Con el botón **Urgencia** de la agenda (al lado de **Nuevo turno**), la veterinaria atiende sin turno. Se
  crea en el momento un turno con motivo **Urgencia**, ya en atención, y al guardar se abre el formulario de
  la consulta.
- Es la única forma de atender sin un turno del día. **«Nuevo turno» no ofrece el motivo Urgencia.**
- Mientras está abierto el formulario de la urgencia (o el de un turno nuevo), se ve solo el formulario, sin
  la agenda del día.
- **Fecha y hora son opcionales**: si quedan vacías, la urgencia es de ahora. Pueden ser **anteriores a hoy**,
  por si el veterinario atendió una urgencia y olvidó cargarla; **nunca futuras** (una urgencia no se
  programa). Valen también un día que no se atiende o fuera del horario de atención.
- **Precio**: el precio de la consulta de Configuración, **sin descuento de promoción**.
- No respeta la anticipación ni las superposiciones (es una urgencia), pero ocupa su duración en la agenda:
  los turnos que se pidan después no la pisan.
- No le llega aviso al cliente: está en la veterinaria.
- **La veterinaria solo da de alta mascotas en una urgencia.** Fuera de una urgencia, las mascotas las carga
  su dueño desde su panel.

### Urgencia de una mascota que no está cargada
1. **Si el dueño ya tiene cuenta**, la veterinaria lo busca (por nombre, mail o teléfono), da de alta la
   mascota a su nombre y sigue con la consulta. Si escribe el mail de una cuenta que ya existe, se usa esa
   cuenta: nunca se crea otra con el mismo mail.
2. **Si el dueño no tiene cuenta**, la veterinaria carga solo lo mínimo: **nombre, mail y teléfono** del
   dueño, sin contraseña, y después la mascota. Esa cuenta queda **sin activar**: con ella no se puede
   iniciar sesión, y en Clientes aparece como «Sin activar».
3. Al guardar, la pantalla le dice a la veterinaria qué decirle al cliente: *«Decile a Juan que entre a
   HuellaVet y se registre con este mismo mail y este mismo teléfono: ahí va a ver a Toby y su consulta»*.
4. **Cuando el cliente se registra con ese mail**, el sistema ve que es una cuenta sin activar y le manda el
   **código por WhatsApp al teléfono que cargó la veterinaria** (el mismo paso del registro de siempre):
   - **El teléfono del registro tiene que coincidir** con el que cargó la veterinaria. Con el código correcto,
     el cliente elige su contraseña y la cuenta queda activa, con su mascota, su historial y su factura.
   - **Puede cambiar el nombre** que cargó la veterinaria: vale el que escribe él al registrarse.
   - **Si el teléfono no coincide**, no se activa y el registro responde *«Ese mail ya está registrado en la
     veterinaria: consultá con ellos»*, sin mostrar ningún otro dato.
5. **Por qué el teléfono y el código, y no solo el mail:** si con poner el mail alcanzara, cualquiera que
   supiera el mail de un cliente se quedaría con su cuenta, su mascota y su historial clínico. El código por
   WhatsApp al teléfono que dio el dueño en la veterinaria prueba que es él.
6. **No hace falta una migración**: la cuenta sin activar se guarda con la contraseña vacía. Ninguna
   contraseña coincide con una vacía, así que no puede iniciar sesión hasta que el cliente la activa.

## 3. Reseñas

- Un cliente puede dejar **una reseña por mes calendario** (el mes en hora de Argentina). Las que ya existen
  quedan como están.
- Las reseñas **no se editan**: el cliente las puede **borrar**. Si borra la del mes, puede escribir otra ese
  mismo mes: es la forma de corregirla.
- La veterinaria **solo responde**: no las borra ni las edita.

## 4. Máximo de stock

- Un producto o un insumo puede tener como máximo **1.000.000 de unidades**, y cada carga o retiro de stock es
  de hasta **100.000 unidades** (Inventario: `ValidadorProducto` e `InsumoValidador`).
- **Por qué:** ninguna veterinaria tiene tanto stock de un producto; el tope frena un error de tipeo (un
  cero de más) antes de que quede en el stock, en los movimientos y en los reportes, y deja los números lejos
  del límite de las columnas de la base.

## 5. Cuenta bloqueada por intentos fallidos

- **5 intentos fallidos en 15 minutos** bloquean el login de esa cuenta durante 15 minutos. Un login correcto
  reinicia el contador (Backend, ver `SEGURIDAD.md`).
- El error de un login fallido es el mismo para el correo y para la contraseña («Email o contraseña
  incorrectos»): así no se revela qué correos están registrados.
- **La excepción, aceptada:** una cuenta bloqueada responde `429` con cuánto falta para volver a intentar,
  aunque la contraseña sea la correcta. Eso revela que el correo existe, pero **solo después de 5 intentos
  fallidos sobre esa cuenta**.
- **Por qué la aceptamos:** antes respondía lo mismo que un login fallido y la persona no entendía por qué no
  podía entrar con su contraseña correcta. Averiguar si un correo existe cuesta 5 intentos y deja esa cuenta
  bloqueada 15 minutos, así que no sirve para probar muchos correos.

## 6. Sin permiso (403) y sin sesión (401)

- **Sin sesión (401):** la página manda al login.
- **Con sesión pero sin permiso (403):** la página muestra «No tenés permiso para ver esto» y un botón para
  volver al panel. No manda al login, porque la persona ya inició sesión.
- Ejemplo: la rescatista que abre el historial clínico de una mascota a su cargo.

## 7. Lo que el motor de recomendaciones no hace

El motor (Reportes) hace los avisos de vacunas próximas y vencidas, los controles de adopción, el stock bajo,
qué productos liquidar y qué franjas de turnos promocionar. **No están implementados** y la documentación no los
promete:
- el descuento por primera compra o primer turno;
- los avisos de recompra;
- los productos recomendados.

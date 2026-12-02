# Manual de usuario · GanaderíaPro

GanaderíaPro es un sistema para registrar y gestionar el ganado de un rancho: animales, corrales, sanidad, reproducción y el equipo de trabajo. Funciona en el navegador y en el celular (Android), incluso sin señal.

## Contenido

1. [Primeros pasos](#1-primeros-pasos)
2. [La pantalla principal](#2-la-pantalla-principal)
3. [Animales](#3-animales)
4. [Corrales](#4-corrales)
5. [Sanidad](#5-sanidad)
6. [Socios y colaboradores](#6-socios-y-colaboradores)
7. [Asistente](#7-asistente)
8. [Notificaciones](#8-notificaciones)
9. [Trabajar sin conexión](#9-trabajar-sin-conexión)
10. [Roles y permisos](#10-roles-y-permisos)
11. [Planes](#11-planes)
12. [Preguntas frecuentes](#12-preguntas-frecuentes)

---

## 1. Primeros pasos

### Crear una cuenta

1. Entrá al sitio público y hacé clic en **Crear cuenta**.
2. Completá tu nombre, el nombre del rancho, tu correo y una contraseña.
   - La contraseña debe tener **al menos 8 caracteres, con una letra y un número**.
   - Un correo solo puede usarse en una cuenta.
3. Al crear la cuenta quedás como **Propietario** del rancho, con el plan **Básico** y **10 días de prueba gratis**.

### Iniciar y cerrar sesión

- Para entrar: **Iniciar sesión**, con tu correo y contraseña. Si algún dato está mal, el sistema no dice cuál, por seguridad.
- Para salir: **Cerrar sesión**, al pie del menú lateral.

### Entrar con una invitación

Si el propietario te invitó como socio o colaborador, te va a pasar un **enlace**. Abrilo, elegí tu contraseña y ya podés entrar con tu correo.

### Instalar en el celular

- **Android:** instalá el archivo `app-release.apk` que te comparta el equipo.
- **Desde el navegador del celular:** abrí la app en Chrome, tocá el menú **⋮** y elegí **Agregar a pantalla de inicio**.

---

## 2. La pantalla principal

![Tablero](img/tablero.jpg)

- **Menú lateral:** Tablero, Animales, Corrales, Sanidad (grupo *Principal*); Socios, Colaboradores (*Equipo*); Asistente (*Herramientas*). Cada usuario ve solo los módulos que su rol permite.
- **Barra superior:** el nombre del rancho, tu rol, el indicador de conexión, la campana de notificaciones y tu perfil.
- **Tablero:** ocho indicadores del rancho:

| Indicador | Qué cuenta |
|---|---|
| Animales activos | Animales en estado Activo |
| Machos activos / Hembras activas | Activos por sexo |
| Vacunados | Animales activos con al menos una vacunación |
| Vacunaciones pendientes | Dosis vencidas o que vencen en los próximos 7 días |
| Próximas a parir | Hembras con parto probable en los próximos 30 días |
| Fallecidos del año | Bajas por fallecimiento en el año en curso |
| Corrales activos | Corrales no desactivados |

Debajo se ve cuánto usás de tu plan (animales, colaboradores y socios).

---

## 3. Animales

### Registrar animales

Hay dos formas de registrar un animal, según cómo llegó al rancho:

- **Ingreso (compra o traslado):** **Animales → Registrar ingreso**, con la fecha de ingreso, la procedencia y el peso de ingreso.
- **Nacimiento en el rancho:** **Animales → Registrar nacimiento**: elegís la madre, la fecha y las crías (identificación, sexo, peso al nacer). Si la madre tenía una preñez abierta, queda registrado como su parto. También se puede hacer desde la ficha de la madre con **Registrar parto**.

Para un ingreso:

1. **Animales → Registrar ingreso.**
2. Se abre una tabla: cada fila es un animal. Completá:
   - **Identificación \*** (el número del arete): solo letras, números y guiones; se escribe en mayúsculas y no puede repetirse en el rancho, ni siquiera con animales dados de baja.
   - **Nombre** (opcional), **Sexo \***, **Raza \***, **Fecha de nacimiento \*** (no futura, hasta 25 años atrás) y **Peso al nacer** (opcional, entre 10 y 80 kg).
3. **Valores por defecto:** arriba podés fijar sexo, raza o fecha para que se completen solos en las filas nuevas.
4. Con **Agregar fila** sumás animales; con los botones de cada fila podés abrir el detalle, duplicarla o quitarla.
5. **Datos del ingreso:** debajo de la tabla, elegí la **fecha de ingreso** (por defecto, hoy; no puede ser futura ni anterior al nacimiento) y, si querés, la **procedencia** (feria, vendedor o estancia). Se aplican a todos los animales de la carga.
6. **Cargar N animales** guarda todo.

### Buscar y filtrar

En el listado podés buscar por identificación, nombre o raza, y filtrar por categoría, sexo, estado y raza. Por defecto se muestran solo los animales **Activos**.

### Ficha del animal

Al abrir un animal ves sus datos y estas secciones:

- **Editar:** cambia los datos del animal.
- **Pesajes:** registrá el peso con su fecha (mayor que 0 y hasta 1500 kg). El peso actual es el del pesaje más reciente; un pesaje con fecha anterior se agrega al historial sin cambiar el peso actual.
- **Reproducción** (solo hembras): registrá la **fecha de servicio** y el sistema calcula el **parto probable** (servicio + 283 días). Después podés registrar el diagnóstico, el **parto** o un **aborto**; los dos últimos cierran la preñez.
  - Al **registrar el parto** se cargan también las **crías**: identificación, sexo, peso al nacer y nombre (opcional). Cada cría se registra como **nacida en el rancho**, hija de la madre, con su raza, con la fecha del parto como nacimiento y en el corral de la madre (si está lleno, queda sin corral y el sistema avisa). Se pueden agregar hasta 3 crías (mellizos) o quitar la cría si nació muerta.
  - La ficha de la madre muestra sus **crías nacidas en el rancho**, y la ficha de cada cría muestra su **madre**.
- **Cambiar corral:** mueve el animal a otro corral.
- **Historial:** línea de tiempo con vacunaciones, tratamientos, pesajes y movimientos de corral, del más reciente al más antiguo, con quién registró cada uno.

### Dar de baja o eliminar

- **Baja** (venta o fallecimiento): el animal deja de contarse como activo pero conserva todo su historial. Es definitiva.
- **Eliminar:** solo para registros cargados por error y **sin eventos** (vacunas, pesajes, movimientos, etc.).

### Excel

Con el botón **Excel** del listado:

- **Descargar plantilla:** archivo con las columnas que espera la importación.
- **Importar desde Excel:** carga hasta 500 animales de una vez. Las filas con errores se informan con su número y motivo; las correctas se guardan.
- **Exportar a Excel:** descarga el listado de animales.

---

## 4. Corrales

- **Nuevo corral:** nombre (único en el rancho) y capacidad máxima. Podés elegir animales al crearlo.
  - Por defecto se ofrecen solo los animales **sin corral**. Para traer animales de otro corral activá **Incluir animales que ya están en otro corral**; antes de guardar, el sistema te pide confirmar que se van a mover.
  - No se pueden asignar más animales que la capacidad.
- Cada tarjeta muestra los animales activos, la capacidad y el porcentaje de ocupación.
- **Editar:** cambia el nombre o la capacidad (no puede quedar por debajo de los animales que ya tiene).
- **Desactivar:** solo con el corral vacío. No se borra su historial; con **Mostrar inactivos** lo volvés a ver.
- Cuando un corral llega al 100 %, el encargado de corrales recibe una notificación.

---

## 5. Sanidad

### Vacunaciones

1. **Sanidad → Registrar vacunación.**
2. Elegí los animales (uno, varios o todos), la vacuna, la dosis, la fecha de aplicación y, si corresponde, la **fecha de próxima dosis**.
3. Si un animal ya tiene esa vacuna programada, el sistema avisa y te deja omitirlo.

Una vacunación queda **pendiente** si su próxima dosis ya venció o vence en los próximos 7 días. Las pendientes aparecen en Sanidad ordenadas por fecha y generan una notificación al veterinario y al propietario.

### Tratamientos

**Registrar tratamiento:** animal, diagnóstico, medicamento, dosis, fecha de inicio y duración en días. Los tratamientos en curso y terminados se ven en pestañas separadas, y se puede anotar su seguimiento.

---

## 6. Socios y colaboradores

Solo el propietario gestiona el equipo.

- **Colaboradores → Invitar colaborador:** nombre, correo y rol (veterinario, encargado de corrales o encargado de ingreso). El sistema genera un **enlace de invitación** para que copies y le pases.
- **Socios → Invitar socio:** nombre y correo. El socio tiene acceso de **solo lectura**.
- El listado muestra el estado de cada uno (pendiente, activo o inactivo) y su último acceso. Si una invitación venció, usá **Generar nuevo enlace**.

---

## 7. Asistente

Respondé preguntas sobre el rancho sin recorrer los módulos.

- Tocá una de las **preguntas frecuentes** o escribí la tuya, por ejemplo: «¿Cuántas hembras hay?», «¿Cuántos animales hay en cada corral?», «¿Cuánto pesa el arete AR-001?».
- Las respuestas salen de los datos reales del rancho y respetan los permisos de tu rol.
- Si la pregunta no se reconoce, el asistente muestra ejemplos de preguntas que entiende.
- Si falta el dato (por ejemplo, un animal sin pesajes), responde «No encontramos información actualizada sobre este dato», dice **quién debe registrarlo** y le envía una notificación. Si se repite la misma consulta dentro de 24 horas, no se duplica el aviso.

---

## 8. Notificaciones

La **campana** de la barra superior muestra cuántas notificaciones sin leer tenés. Avisa de vacunaciones pendientes, corrales llenos, partos próximos (15 días o menos), datos faltantes y fin de tratamientos. Al abrir una notificación te lleva al registro relacionado; podés **marcar todas como leídas**.

---

## 9. Trabajar sin conexión

- Si se pierde internet, en menos de 5 segundos aparece el indicador **Sin conexión** con la cantidad de registros pendientes.
- Sin conexión podés **registrar animales**; quedan en el listado como **Pendiente de sincronizar** y se conservan aunque cierres el navegador. Editar, eliminar o dar de baja requiere conexión.
- Al volver la conexión, los pendientes se envían solos (en hasta 30 segundos) y se muestra cuántos se sincronizaron.
- Si una identificación ya existía en el servidor, el registro queda en **Conflicto**: corregí la identificación y reenvialo, o descartalo.

---

## 10. Roles y permisos

| Módulo | Propietario | Socio | Veterinario | Enc. de corrales | Enc. de ingreso |
|---|---|---|---|---|---|
| Animales | Editar | Ver | Ver | Ver | Editar |
| Pesajes | Editar | Ver | Editar | Editar | Editar |
| Corrales | Editar | Ver | Ver | Editar | Ver |
| Sanidad | Editar | Ver | Editar | Ver | Ver |
| Reproducción | Editar | Ver | Editar | Ver | Ver |
| Socios y colaboradores | Editar | — | — | — | — |
| Importar Excel | Sí | — | — | — | Sí |
| Exportar Excel | Sí | Sí | — | — | Sí |
| Tablero y asistente | Ver | Ver | Ver | Ver | Ver |

Quien no tiene permiso no ve el módulo en el menú; si entra por la dirección directa, ve «No tienes permiso para acceder a este módulo».

---

## 11. Planes

| Plan | Animales activos | Socios | Colaboradores |
|---|---|---|---|
| Básico | 100 | 2 | 3 |
| Intermedio | 200 | 4 | 5 |
| Superior | Sin límite | Sin límite | Sin límite |

Los animales dados de baja no cuentan para el límite. Al llegar al 90 % de un límite aparece un aviso, y al 100 % el sistema no deja registrar más (tampoco por importación ni sincronización).

---

## 12. Preguntas frecuentes

**La app tarda en cargar la primera vez.** En la versión publicada gratis el servidor se duerme si nadie lo usa; tarda alrededor de un minuto en despertar.

**No veo un módulo en el menú.** Tu rol no tiene acceso. Pedile al propietario que revise tu rol.

**Me equivoqué al cargar un animal.** Si no tiene eventos, podés **eliminarlo**; si ya tiene, **editalo**.

**Cargué un animal sin señal y dice Conflicto.** Ya existía otro con esa identificación: corregila y reenviá el registro.

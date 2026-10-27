# Kuolki para iOS

App de chat en SwiftUI (iOS 17 o superior): inicio de sesión de administración, chats con modos y esfuerzo, proyectos, carpetas, ajustes, privacidad, plan y pagos, puntos y panel de administración. Interfaz en gris claro y oscuro; verde, amarillo y rojo de macOS solo para estados.

## Novedades de esta versión

- **Ajustes por dentro, todos con el diseño nuevo:** General, Apariencia, Modelos y modos, Navegación, Voz, Memoria, Conectores, Privacidad, Cuenta, Puntos y **Plan y pagos** (con su hoja «Elige cómo pagar», la verificación de estudiante y el equipo de Negocios) usan las mismas tarjetas blancas que la portada de Ajustes (adiós a las listas grises). Opciones en botones de cápsula, menús que muestran el valor elegido, interruptores con ícono y notas debajo de cada tarjeta. En Apariencia, el tema se elige con tres miniaturas (Sistema, Claro y Oscuro) que muestran cómo se ve el chat.
- **Conectores de verdad:** en Ajustes › Conectores, **Conectar** abre la página de Google o de Notion en una ventana segura y vuelve sola a Kuolki. Se ve con qué cuenta quedó conectado cada servicio; se pone en pausa con el interruptor o se desconecta (el acceso se borra del servidor y de Google). Lithium busca y lee tus documentos de Drive, tus correos, tu agenda y tus páginas de Notion; **crear un evento o dejar un borrador de correo siempre pide permiso** (o no, si activas «Hacer cambios sin preguntar»). La llave de este iPhone y las claves de tus MCP van en el Llavero.
- **Tus propios conectores (MCP)** con clave opcional: al agregarlos se prueban y se ve cuántas herramientas tienen; se pausan o se quitan desde el menú «…».
- **Un chat más capaz:** Lithium usa varias herramientas a la vez y muestra cada paso con su ícono (Drive, Gmail, Calendar, Notion, calculadora, memoria, imágenes). Calcula exacto, guarda y olvida datos de tu memoria por su cuenta (con «Deshacer» debajo de la respuesta), crea imágenes dentro de la respuesta y, cuando un chat se hace muy largo, resume lo anterior para seguir sin cortarse (verás una línea «Lo anterior quedó resumido»).

- **Widgets** para la pantalla de inicio y la pantalla bloqueada (mantén presionado el inicio › + › Kuolki):
  - **Pregúntale a Lithium** (pequeño y mediano): abre un chat nuevo con el teclado listo; el mediano trae además Hablar, Foto e Imagen. En la pantalla bloqueada, un botón redondo o rectangular.
  - **Tu uso** (pequeño y mediano): la sesión de 5 horas en un anillo y la semana en una barra, con la hora en que se recargan. Se pone en 0 sola cuando empieza la sesión nueva. En la pantalla bloqueada, un medidor.
  - **Tasa BCV** (pequeño y en la pantalla bloqueada): el euro y el dólar del día; al tocarla abre un chat para convertir un monto.
  - **Chats recientes** (mediano y grande): tus últimos chats, un toque para volver a cada uno, y + para uno nuevo.
- **Planes Estudiantes y Negocios.** Estudiantes: el Mensual a $6 al mes ($60 al año), después de verificar con correo de estudiante o foto del carnet (se revisa en Administración › Pagos). Negocios: $20 por persona al mes ($200 al año), desde 2 personas, 1,5 veces el uso del Mensual, con equipo, RIF para la factura e invitaciones; se paga en la web.

- **Menú lateral como el de Claude:** la pantalla se desliza a la derecha con las esquinas redondeadas y deja ver el menú debajo. Se abre y se cierra con la misma animación, deslizando o tocando (ya no desaparece de golpe al deslizar). Arriba el nombre y un botón redondo de buscar; abajo tu cuenta y un botón **Nuevo chat**; los chats en «Recientes» con su ícono.
- **Imágenes reales y sin créditos:** se quitaron los créditos, los paquetes y el video. Cada imagen se descuenta de tu uso (sesión y semana) como los tokens, unos $0,005 cada una. Con el servidor conectado (y `IMAGE_API_KEY` puesta) las imágenes son reales: se guardan en el iPhone y se comparten o guardan en Fotos con el botón de descargar.
- **Ya no se encima el texto:** las tablas tienen columnas de ancho fijo, y el chat usa una lista normal en lugar de una perezosa (la perezosa podía dibujar un mensaje encima de otro mientras las respuestas cambiaban de tamaño).
- **Inicio centrado de verdad**, con el aura detrás del logo (ya no sale un cuadro rosado) y una barra de arriba que tapa bien lo que pasa por debajo.
- **Más fluida:** el aura de color ya no usa desenfoque en vivo (era lo que más costaba al mover el menú) y la barra de uso no muestra un punto cuando está en 0 %.

- **Apariencia que funciona al instante:** el tema (Sistema, Claro, Oscuro), la letra y el tamaño cambian en el momento, también dentro de Ajustes. Tres letras: **Kuolki** (Bricolage Grotesque), **Sistema** (la del iPhone) y **Clásica** (con serifa). La vista previa muestra un chat real con lo que elegiste. El tamaño ahora se nota más (Pequeña, Normal, Grande).
- **Más rápida:** cada parte de los datos (chats, ajustes, uso, plan…) se observa por separado, así que escribir o recibir una respuesta ya no redibuja toda la app; el guardado va en segundo plano. El menú lateral es sólido (sin cristal ni sombra en vivo), no mueve la pantalla de atrás y solo se dibuja cuando se ve: sigue el dedo sin tirones.
- **Pantalla de carga** de 0,8 s con el logo y el nombre de Kuolki.
- **Ajustes con el diseño nuevo:** tarjetas blancas de esquinas grandes, íconos de línea (sin cuadros de color), títulos de sección normales y botón redondo para cerrar.
- **Inicio centrado** en la pantalla.
- **Elegir el modelo** y el botón **+** abren una hoja desde abajo: a media altura lo principal y, deslizando hacia arriba, todas las opciones (modo, razonamiento, chat temporal, fotos recientes, búsqueda, imágenes, conectores…).

- **Planes nuevos:** Gratis, Semanal $4, Mensual $12, Mensual 5× $59 y Mensual 20× $199, con IVA incluido. El Mensual, el 5× y el 20× también se pagan por año ($120, $588 y $2.148). Se cambian en Ajustes › Plan y pagos. El Gratis solo tiene el modo rápido.
- **Elige cómo pagar:** al tocar Pagar, la persona elige **Pagar con Apple** (suscripción de la App Store) o **Pagar en la web** (abre tu app web en Safari, con su cuenta y el plan elegido, para pagar con Pago Móvil, USDT, USDC o tarjeta). También está **Restaurar compras de Apple**.
- Para vender solo con Apple, cambia `Brand.webPayButton` a `false` en `Models.swift` y vuelve a compilar.

- **iPhone rehecho como en los videos:** barra de cristal arriba (menú, «Lithium 1.1» y dos botones) que cabe en cualquier iPhone, también con Zoom de pantalla; ya no se encima nada.
- **Menú lateral que sigue tu dedo:** desliza a la derecha en cualquier parte para abrirlo y a la izquierda (o toca afuera) para cerrarlo. Los chats van en filas simples, sin cuadros; mantén presionado un chat para fijarlo, renombrarlo, moverlo o eliminarlo.
- **Inicio con el cuadro de texto al centro**, como en la web; en el chat queda flotando abajo, de cristal.
- **Ajustes en una hoja** que se cierra deslizando hacia abajo, con las páginas internas que vuelven deslizando a la derecha.
- **Diseño nuevo, igual al de la web:** fuente Bricolage Grotesque, colores de iOS 26, aura de color en el inicio, tarjetas de modos, botón de enviar con degradado y selector de modelo en cápsula de cristal.
- **Liquid Glass:** si compilas con **Xcode 26** para iOS 26 o superior, las barras, menús y botones usan el cristal real de Apple. Con Xcode 16 o en iPhones con iOS 17 a 18 se ve un cristal esmerilado parecido.
- **Editar lo que mandaste:** toca el lápiz debajo de tu mensaje, cambia el texto y pulsa Enviar. Kuolki responde de nuevo y guarda las versiones anteriores; las recorres con las flechas «‹ 1/2 ›».

- Páginas y presentaciones en vivo, como archivos que se abren y se ven al instante.
- Lithium puede buscar en internet y entrar a páginas (te pide permiso, o en automático).
- Navegador integrado, comandos con «/», lista de dispositivos conectados.
- Las respuestas siguen en el servidor aunque cierres la app, y te llega un aviso al terminar.
- Pago por región: Pago Móvil solo en Venezuela (se elige solo); en otros países, tarjeta y USDT/USDC.
- Kuolki Dev en el iPhone: se abre desde la barra lateral (o con /dev) y usa la app web que publicaste, ya con tu cuenta y tu servidor. La primera vez pega la dirección de GitHub Pages.
- Fotos: Lithium entiende recibos, tareas, documentos y capturas (el servidor necesita VISION_API_KEY).
- Investigación a fondo (con /investigar o en el menú +), gráficos y calculadoras dentro de las respuestas.
- El uso se mide en tokens y se muestra en porcentaje: la sesión de 5 horas y la semana.
- Se quitó Telegram.

## Probar en el simulador (con capturas)

En un Mac con Xcode, abre Terminal en esta carpeta y escribe:

```
bash probar-simulador.sh
```

Compila la app para el simulador, abre un iPhone, entra ya con una sesión de prueba (solo existe en las compilaciones de prueba, nunca en el `.ipa`) y recorre el inicio, el chat y cada página de Ajustes en tema claro, en oscuro y con la letra muy grande. Revisa que la app no se cierre sola y deja todo en `capturas/index.html`. Si algo no compila, muestra los errores.

En GitHub lo mismo corre solo: el flujo **Compilar IPA** tiene ahora un segundo paso, **probar**, que sube las capturas como `Kuolki-capturas`.

Cada página de Ajustes también se abre con un enlace: `liminal://ajustes/conectores`, `liminal://ajustes/plan`, `liminal://ajustes/memoria`…

## Widgets: el App Group

La app y los widgets comparten los datos (tu uso, la tasa y los chats recientes) con el App Group `group.app.liminal.Liminal`. Ya está puesto en `Config/Liminal.entitlements` y `Config/LiminalWidgets.entitlements`.

- **En Xcode con tu cuenta:** en cada objetivo (Liminal y LiminalWidgets) › Signing & Capabilities, revisa que aparezca **App Groups** con ese grupo marcado. Si Xcode dice que el grupo ya existe en otra cuenta, cambia el nombre en los dos archivos `.entitlements` y en `Shared/WidgetData.swift` (`group`).
- **Con AltServer:** `compilar-ipa.sh` y la compilación de GitHub dejan el permiso dentro de la app para que AltServer registre el grupo al firmarla.
- Si el grupo no está, los widgets igual funcionan como accesos rápidos, pero sin tus datos (dicen «Abre Kuolki…»).

## Abrir en Xcode

1. Necesitas una Mac con Xcode 16 o superior (Xcode 26 para el Liquid Glass completo).
2. Abre `Liminal.xcodeproj`.
3. En **Signing & Capabilities**, elige tu equipo (tu Apple ID sirve).
4. Elige un iPhone o el simulador y pulsa ▶︎.

## Sacar el archivo .ipa para AltServer

El .ipa solo se puede compilar con Xcode en una Mac. Dos caminos:

**Con tu Mac (un comando)**

Abre Terminal en esta carpeta y escribe `bash compilar-ipa.sh`. Deja `Kuolki.ipa` aquí mismo. Usa Xcode 26 si lo tienes instalado.

**Con tu Mac (a mano)**

1. En Xcode, elige **Any iOS Device (arm64)** y pulsa **Product › Build**.
2. En **Product › Show Build Folder in Finder**, entra a `Products/Debug-iphoneos` y copia `Liminal.app` (el proyecto conserva su nombre interno; en el iPhone se llama Kuolki).
3. Crea una carpeta llamada `Payload`, mete `Liminal.app` adentro, comprime la carpeta y cambia `Payload.zip` por `Kuolki.ipa`.

**Sin Mac, con GitHub (gratis)**

1. Sube esta carpeta a un repositorio de GitHub. Si ya tenías una versión anterior, reemplaza **todos** los archivos (incluida la carpeta `Liminal/Fonts` y `.github`); si no, el .ipa sale con el diseño viejo.
2. En la pestaña **Actions**, abre **Compilar IPA** y pulsa **Run workflow**.
3. Cuando termine (unos 5 minutos), descarga **Kuolki-ipa** al final de la página.

**Instalar con AltServer**

1. Abre AltServer en tu computadora con el iPhone conectado por cable.
2. Desde AltStore en el iPhone, toca **+** y elige `Kuolki.ipa`.
3. Con un Apple ID gratis, la app dura 7 días: renuévala desde AltStore.

## Respuestas reales con DeepSeek

- La clave de DeepSeek nunca va en la app: va en el servidor de Lithium (carpeta `Kuolki-Servidor`, un Worker de Cloudflare gratis). Sigue su `LEEME.md`.
- Luego, en la app: **Administración › Planes › Servidor de Lithium 1.1**, pega la dirección del servidor y la clave de la app, pulsa **Probar conexión** y **Guardar cambios**.
- Con el servidor, las respuestas llegan poco a poco, el modo avanzado muestra su razonamiento real y la conversación en vivo responde con Lithium. Sin servidor, la app sigue con respuestas de demostración.
- La búsqueda en internet y la lectura de Word todavía no pasan por el servidor.

## Conversación en vivo

- Con el chat vacío, el botón de enviar se convierte en un botón de ondas. Tócalo y habla: cuando haces una pausa, Lithium responde en voz alta y vuelve a escucharte. También está en el botón **+**.
- Toca el círculo para interrumpir a Lithium. Puedes pausar el micrófono o terminar; la conversación queda escrita en un chat.
- Si abres la conversación dentro de un chat, sigue ese chat. La memoria funciona igual: «recuerda que…» también por voz.
- Tu voz se convierte en texto en el iPhone cuando el equipo lo permite (sale un candado arriba), así que el audio no sale del teléfono. Lithium solo recibe el texto.
- **Costo:** escuchar y hablar no cuestan nada; cada respuesta cuenta como un mensaje del plan, igual que escribir.
- Sin el servidor, Lithium ya responde de verdad la tasa del BCV («¿a cuánto está el dólar?»), conversiones («¿cuánto son 20 dólares?»), la hora y la fecha. El resto son respuestas de demostración.
- La velocidad de la voz se cambia en **Ajustes › Voz e Isla Dinámica**.
- La primera vez, la app pide permiso de micrófono y de reconocimiento de voz.

## Isla Dinámica y pantalla bloqueada

- Mientras Lithium crea una imagen o un video, o piensa una respuesta larga en modo avanzado, ves el avance en la Isla Dinámica (iPhone 14 Pro y más nuevos) o en la pantalla bloqueada (todos los iPhone con iOS 17). Al terminar, tocas el aviso y se abre ese chat.
- Durante la conversación en vivo, la Isla Dinámica muestra si Lithium te escucha, piensa o habla, con botones para pausar el micrófono o terminar sin abrir la app.
- Verde: escuchando, hablando o listo. Amarillo: trabajando. Rojo: en pausa o cancelado.
- Se apaga en **Ajustes › Voz e Isla Dinámica** (o en Ajustes del iPhone › Kuolki).
- Por ahora la app actualiza el aviso mientras sigue abierta o recién cerrada. Con el servidor, las actualizaciones llegarán por notificaciones push aunque la app esté cerrada.
- Va en una extensión aparte (`LiminalWidgets`), que AltStore firma junto con la app. Con un Apple ID gratis, cuenta como un segundo App ID (el límite es 10 por semana).

## Un solo modelo: Lithium 1.1

- Tus clientes solo ven **Lithium 1.1**. Para cambiar el nombre, edita `Brand.modelName` en `Models.swift`.
- Detrás funcionan DeepSeek V4 Pro (principal), Qwen y GLM (respaldo). Solo los ves en Administración › Planes; la app no nombra ninguna otra IA.
- Sus licencias abiertas (MIT y Apache 2.0) no piden mostrar sus nombres en la app.

## Imágenes

- No hay créditos ni paquetes: cada imagen se descuenta de la sesión de 5 horas y de la semana, igual que los tokens de una respuesta. Cuesta unos $0,005 (Z-Image Turbo, licencia Apache 2.0, en fal.ai), así que cabe en el mismo presupuesto del plan.
- En Ajustes › Plan y pagos se ve cuántas imágenes creaste esta semana.
- Para que sean reales, el servidor necesita `IMAGE_API_KEY` (ver LEEME-VPS del servidor). Sin servidor, la app muestra un dibujo de demostración.
- Ya no se crean videos; los chats viejos con videos se ven como imagen.

## Archivos, búsqueda, conectores y exportar

- **Botón +:** subir archivos, elegir fotos, tomar una foto, grabar una nota de voz, buscar en internet, crear imagen o video, y conectores.
- **Lectura en el teléfono:** PDF (texto y páginas con PDFKit), duración de audios, tamaño y miniatura de fotos. Los Word y Excel se leen en el servidor cuando esté conectado.
- **Exportar:** cada respuesta se descarga como PDF o Word (.docx) y se abre en un editor para corregirla antes. Se comparte con la hoja de iOS: Archivos, WhatsApp, imprimir…
- **Documentos:** cuando pides un Word, un PDF o un documento, Lithium lo escribe completo empezando con `# Título` y debajo aparece una tarjeta con **Word**, **PDF** y **Editar**. El Word sale con estilos de título y secciones (se ven en el panel de navegación de Word), negritas y tablas.
- **Conectores:** Google Drive, Gmail, Google Calendar y Notion, con la autorización real de cada servicio (el servidor necesita las claves de Google y Notion: ver la sección Conectores de `LEEME-VPS.md`). WhatsApp Business e Instagram aparecen como «Próximamente». Más tus propios servidores MCP (https), con clave opcional.
- **Memoria:** por temas (sobre ti, tu negocio, cómo te gusta que responda), con «recuerda que…» en el chat, editar, borrar y deshacer.
- La app pide permiso de cámara y micrófono la primera vez que se usan.

## Inicio de sesión con Apple y Google

- El botón de Apple es el oficial de Apple. Para que funcione necesitas la cuenta de desarrollador de Apple de pago y activar «Sign in with Apple» en Signing & Capabilities; con un Apple ID gratis (AltServer) el botón se ve, pero avisa que falta.
- El botón de Google necesita el SDK de Google Sign-In y el servidor de Kuolki. Por ahora muestra un aviso.

## Pagos

### Pagar con Apple (App Store)

La app vende los planes como suscripciones de la App Store (StoreKit 2). Para que funcionen:

1. Firma el **Paid Applications Agreement** en App Store Connect › Business, con tus datos bancarios y fiscales. Si tu banco no aparece en la lista, Apple no puede pagarte ahí.
2. Inscríbete en el **App Store Small Business Program**: Apple cobra 15 % en vez de 30 %.
3. En App Store Connect › tu app › Suscripciones, crea un grupo llamado **Kuolki** con estas 9 suscripciones (los códigos tienen que ser exactamente estos):

| Código del producto | Plan | Duración | Precio sugerido |
|---|---|---|---|
| `kuolki.semanal` | Semanal | 1 semana | $4,00 |
| `kuolki.mensual` | Mensual | 1 mes | $12,00 |
| `kuolki.mensual.anual` | Mensual anual | 1 año | $120,00 |
| `kuolki.5x` | Mensual 5× | 1 mes | $59,00 |
| `kuolki.5x.anual` | Mensual 5× anual | 1 año | $588,00 |
| `kuolki.20x` | Mensual 20× | 1 mes | $199,00 |
| `kuolki.20x.anual` | Mensual 20× anual | 1 año | $2.148,00 |
| `kuolki.estudiante` | Estudiantes | 1 mes | $6,00 |
| `kuolki.estudiante.anual` | Estudiantes anual | 1 año | $60,00 |

   El plan **Negocios** no se vende con Apple: varias personas y una factura a nombre de la empresa se pagan en la web (Apple lo permite para planes que se venden a organizaciones). En el iPhone ese plan solo muestra «Pagar en la web». El de **Estudiantes** solo deja pagar después de verificar.

   Ordénalas en el grupo de mayor a menor (20× anual arriba, Semanal abajo) para que Apple sepa qué es subir o bajar de plan. Puedes poner precios un poco más altos que en la web para cubrir la comisión.
4. **Para probar sin App Store Connect:** en Xcode, Product › Scheme › Edit Scheme › Run › Options › StoreKit Configuration › elige `Kuolki.storekit` (está junto a este README). Así puedes comprar de prueba en el simulador o en tu iPhone conectado.

Cada compra lleva un identificador fijo de la cuenta (`appAccountToken`), para que el servidor pueda confirmarla con Apple cuando los pagos se muevan allá.

### Pagar en la web

El botón abre en Safari la app web (la dirección de Administración › Kuolki Dev, o `https://gabrielarnaldopa.github.io/kuolki/` si está vacía) con la cuenta y el plan elegidos, directo en «Pagar tu plan»:

- **Pago Móvil** en bolívares a la tasa oficial del euro del BCV (o la del dólar, si la cambias en Administración › Planes › Cobros).
- **USDT** (Tron o Solana), **USDC** (Base o Solana) y **tarjeta** (en la página segura del procesador; Kuolki nunca ve la tarjeta).
- Los pagos quedan pendientes y se aprueban en Administración › Pagos. Configura ahí tus datos de Pago Móvil y tus direcciones antes de cobrar.

**Ojo con la revisión de Apple:** fuera de Estados Unidos, las reglas de la App Store (3.1.1) no permiten un botón que lleve a pagar fuera de la app. Apple puede rechazar la versión por ese botón. Si te lo exige, cambia `Brand.webPayButton` a `false` en `Models.swift`, compila y vuelve a enviarla.

## Acceso de administración

- La cuenta de administración es la de `AuthService.adminEmail`.
- La contraseña no está escrita en el código: solo se guarda su huella SHA-256 en `AuthService.adminPasswordHash`.
- Para cambiarla, en Terminal ejecuta `echo -n "tu-nueva-clave" | shasum -a 256` y pega el resultado en `adminPasswordHash`.
- Tras 5 intentos fallidos, el acceso se pausa 30 segundos. "Recordarme" guarda la sesión 30 días en el Llavero; sin eso, dura 12 horas.

**Antes de publicar:** este inicio de sesión funciona solo en el dispositivo. Para usuarios reales, el acceso tiene que pasar a un servidor propio, con las contraseñas guardadas con Argon2 o bcrypt.

## Estructura

| Archivo | Qué tiene |
| --- | --- |
| `LiminalApp.swift` | Arranque, sesión, tema y navegación |
| `LoginView.swift` | Pantalla de inicio de sesión |
| `SidebarView.swift` | Chats, proyectos, carpetas y búsqueda |
| `ChatViews.swift` | Inicio, chat, mensajes, cuadro de texto y Markdown |
| `ProjectView.swift` | Proyecto con instrucciones, archivos y chats |
| `SettingsView.swift` | Todos los ajustes |
| `SettingsKit.swift` | Las piezas de las páginas de Ajustes: tarjetas, filas, interruptores, cápsulas |
| `Connectors.swift` | Conectores (conectar, pausar, desconectar, MCP propios) y lo que dejan las herramientas: memoria, resumen e imágenes |
| `AdminView.swift` | Resumen, usuarios, planes y pagos |
| `AppStore.swift` | Datos, envío de mensajes, límites y guardado |
| `AuthService.swift` | Inicio de sesión y Llavero |
| `Replies.swift` | Respuestas simuladas (escritas y habladas): aquí se conecta tu proveedor de modelos |
| `LiveVoice.swift`, `LiveVoiceView.swift` | Conversación en vivo: escuchar, detectar la pausa y responder en voz alta |
| `LithiumClient.swift` | Habla con el servidor de Lithium y recibe las respuestas poco a poco |
| `LiveActivityController.swift` | Inicia y actualiza el aviso de la Isla Dinámica |
| `Theme.swift`, `LogoMark.swift` | Colores y logo animado |
| `Shared/` | Lo que comparten la app y la extensión: datos del aviso, botones y el logo |
| `LiminalWidgets/` | La extensión que dibuja la Isla Dinámica y el aviso de la pantalla bloqueada |
| `Config/` | Info.plist de la app (audio en segundo plano, enlaces `liminal://`) y de la extensión |

Los chats, usuarios y pagos que trae son de ejemplo.

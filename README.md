# Pulpería Tulita

App móvil Android **offline-first** para el control de inventario, compras,
pagos y ventas de una pulpería de El Viejo, Chinandega (Nicaragua). La app usa
**Flutter** y guarda todos los datos en **SQLite** en el teléfono.

Proyecto académico de la Universidad Tecnológica La Salle (ULSA), León.
Asignaturas: Formulación y Evaluación de Proyecto / Tecnología de la
Información (Unidad 1). Periodo de ejecución: septiembre – diciembre de 2026.



## Qué hace la app

| Función | Descripción |
|---|---|
| Inventario | Lista de productos con nombre, categoría, stock, costo, ganancia y precio de venta. |
| Agregar producto | Formulario con validaciones y vista previa en vivo del precio de venta. |
| Buscar | Filtro por nombre o categoría (ignora mayúsculas y tildes). |
| Editar | Modifica nombre, costo, categoría y cantidad en stock. |
| Eliminar | Con ventana de confirmación para evitar borrados accidentales. |
| Alerta de stock bajo | Aviso cuando el stock llega al mínimo del producto, que por defecto es de 5 unidades. |
| Proveedores y pagos | Catálogo, historial y registro de pagos a cuenta o asociados a una compra. |
| Compras | Pedidos pendientes con fecha de entrega opcional y recepciones con actualización del costo y del inventario. |
| Ventas de contado | Registro de productos vendidos y descuento inmediato del inventario. |
| Reportes | Resumen diario y semanal de compras, ventas, pagos, flujo neto y ganancia estimada. |
| Copia de seguridad | Guarda una copia local de SQLite desde la pantalla de inicio. |

El seguimiento de las entregas se consulta en Compras. Los recordatorios y
la agenda quedan fuera del alcance de la app.

**Reglas de negocio**

- `PricingService` calcula el precio sugerido con el recargo del producto. El recargo por defecto es del 20 %.
- Costo mayor que cero y stock mayor o igual a cero (validado en el formulario y en la tabla SQLite con `CHECK`).
- `AppConstants.stockBajo` fija en 5 unidades el mínimo inicial de cada producto.

**Diseño pensado para una usuaria de la tercera edad:** letra grande, botones
de más de 48 dp, un flujo de pantallas corto y confirmación antes de eliminar.

## Requisitos

| Herramienta | Versión con la que se probó |
|---|---|
| Flutter | 3.50.1 (canal stable) |
| Dart | 3.14.0 |
| Android Studio con Android SDK | Cualquier versión reciente |
| Android NDK (Side by side) | 28.2.13676358 |
| Emulador o teléfono Android | Probado en el emulador `Medium_Phone_API_37.0` |
| Git | Cualquier versión reciente |

Sistema operativo usado por el equipo: Windows 11 con PowerShell.

Si Gradle falla con *"Android sdkmanager did not install NDK ..."*, instale la
versión que indica el mensaje desde **Android Studio → SDK Manager → SDK Tools →
Show Package Details → NDK (Side by side)**.

## Instalación

```powershell
git clone https://github.com/Waflesa/Tulitaa.git
cd Tulitaa
flutter pub get
```

Si la carpeta `android/` no existe en su copia del repositorio, genérela **desde
la raíz del proyecto** (no desde `lib/`):

```powershell
flutter create --platforms=android --project-name=pulperia_tulita .
flutter pub get
```

Sin la opción `--overwrite`, Flutter conserva los archivos existentes y solo
crea los que faltan.

## Configuración

La app **no necesita** claves, tokens, cuentas ni variables de entorno. La base
de datos se crea sola en el primer arranque (archivo SQLite dentro del
almacenamiento privado de la app). Los valores configurables están en
`lib/core/constants/app_constants.dart`:

- `appName`: nombre que se muestra en la barra superior.
- `categorias`: categorías disponibles en el formulario.
- `stockBajo`: umbral de la alerta de stock bajo.
- `dbName` y `dbVersion`: archivo y versión de la base de datos.

No se debe subir al repositorio ninguna clave, contraseña ni token.

## Ejecución

1. Encienda un emulador (Android Studio → Device Manager) o conecte un
   teléfono con depuración USB.
2. Compruebe que Flutter lo detecta:

   ```powershell
   flutter devices
   ```

3. Ejecute la app (la primera compilación puede tardar varios minutos):

   ```powershell
   flutter run -d emulator-5554
   ```

   Cambie `emulator-5554` por el identificador que muestre `flutter devices`.

Para generar un APK de prueba: `flutter build apk --debug`.

**Reiniciar con datos limpios:** desinstale la app del emulador o use
*Configuración → Aplicaciones → Pulpería Tulita → Almacenamiento → Borrar datos*.

## Datos de prueba

La app arranca con el inventario vacío. Los productos de ejemplo, con casos que
activan la alerta de stock bajo y el estado "agotado", están en
[`docs/datos_de_prueba.md`](docs/datos_de_prueba.md). Todos son ficticios; el
proyecto no usa datos personales reales.

## Cómo ejecutar la demostración

El guion paso a paso esta en:
[`docs/guion_demostracion.md`](docs/guion_demostracion.md). Resumen:
cargar los productos de prueba, buscar, editar, provocar la alerta de stock
bajo, eliminar con confirmación y comprobar que los datos persisten al cerrar y
volver a abrir la app.

### Probar compras, pagos y caja

1. Inicia el emulador y ejecuta `flutter run` desde la raíz.
2. En **Inventario**, agrega un producto ficticio con 12 unidades. En **Proveedores y pagos**, agrega un proveedor ficticio.
3. En **Compras → Nueva compra**, selecciona al proveedor y agrega 20 unidades a C$50 cada una. Desactiva **Mercancía recibida** y elige mañana como entrega prevista. Guarda y verifica el aviso en Inicio y que quedan 12 unidades en inventario.
4. Regresa a **Compras** y pulsa **Marcar recibida** en ese pedido. El producto debe tener 32 unidades, costo de C$50 y precio sugerido de C$60.
5. En **Proveedores y pagos → Pagos a proveedores**, registra C$400 y selecciona la compra. En **Nueva venta**, registra 3 unidades del producto a C$60 cada una.
6. En **Reportes**, el resumen de hoy debe mostrar C$180 de ingresos, C$1,000 de compras recibidas, C$400 de pagos, C$150 de costo vendido, C$30 de ganancia y −C$220 de flujo neto. Estos importes suponen que el periodo no tiene otras operaciones. Comprueba también el resumen semanal, que abarca de lunes a domingo.

La prueba automatizada usa una base SQLite independiente dentro del emulador:

```powershell
flutter test integration_test/flujo_operativo_test.dart -d emulator-5554 --no-test-assets
```

Las pruebas cubren la actualización a SQLite v5 desde el inventario original, la v2 de `modulo-base-inicio` y la v4 local. Los archivos de prueba se crean aparte de la base de la aplicación.

## Arquitectura

MVVM con capas separadas, usando `provider` para el estado.

```
lib/
├── core/            # Constantes, tema y utilidades compartidas
│   ├── constants/app_constants.dart
│   ├── theme/app_theme.dart
│   └── utils/formato.dart
├── data/            # Acceso a SQLite
│   ├── database/database_helper.dart
│   ├── models/producto_model.dart
│   └── repositories/producto_repository_impl.dart
├── domain/          # Reglas del negocio (sin Flutter ni SQLite)
│   ├── entities/producto.dart
│   ├── repositories/producto_repository.dart
│   └── services/pricing_service.dart
├── presentation/    # Interfaz y lógica de pantalla
│   ├── screens/     # inventario_screen, producto_form_screen
│   ├── viewmodels/  # inventario_viewmodel
│   └── widgets/     # producto_card
└── main.dart
```

Flujo de datos: **pantalla → ViewModel → repositorio (interfaz) → SQLite**.
La interfaz del repositorio vive en `domain`, por lo que la lógica de negocio
no depende de la base de datos.

## Estado actual y limitaciones

Esta es una versión de prototipo (MVP), todavía no una solución de producción.

- No hay inicio de sesión ni roles de usuario.
- No se registra quién hizo cada operación (trazabilidad pendiente).
- Las ventas se registran de contado, con cantidades enteras y sin anulación.
- No hay comandos de voz.
- La alerta de stock se basa en el mínimo almacenado para cada producto.
- No hay respaldo de datos en la nube: si se desinstala la app, se pierde el
  inventario.
- La prueba de integración en Android cubre la migración del inventario y la
  conciliación de compras, ventas y pagos.
- Solo se generó la plataforma Android.

## Equipo

| Integrante | Usuario de GitHub | Aporte principal |
|---|---|---|
| Fernando Marcelo Arauz Blanco      | MorongaExplosiva |   Fronted   |
| Yessenia Jabriel González Morales  | Yeko04           |   Fronted   |
| Ricardo Alexander Urbina Alvarado  | rurbinaa         |   Fronted   |
| Winston Vidal Reyes Narvaez        | Waflesa          |   Backend   |
| Ramon Antonio Mendoza cano         | SopladoDeHollin  |   Documento |



Para ver la participación de cada integrante:

```powershell
git shortlog -sn --all
git log --format="%h | %an | %ad | %s" --date=short
```

Cada integrante debe configurar su identidad antes de hacer commits, con el
mismo correo de su cuenta de GitHub:

```powershell
git config user.name "Su Nombre"
git config user.email "su-correo@ejemplo.com"
```

## Licencia y atribuciones

Código del proyecto bajo licencia MIT (ver [`LICENSE`](LICENSE)).
Los componentes de terceros y sus licencias están listados en
[`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).

  **APK de prueba:** descárguelo desde
  [Releases](https://github.com/Waflesa/Tulitaa/releases/tag/v0.1.0).

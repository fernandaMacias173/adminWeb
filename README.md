# EventaFlex: panel de administración (ADMIN)

Panel web del superadministrador (Flutter Web, DERCAS 7 v2.10, tareas F9.0 a F9.5).

- **Acceso:** correo y contraseña con el claim `admin: true`. Una cuenta sin el claim ve "Acceso restringido" y su sesión se cierra antes de leer datos. No hay registro público.
- **Resumen:** negocios registrados, activos y suspendidos, rubros más frecuentes y últimos accesos.
- **Negocios:** búsqueda por nombre, correo o rubro, filtro por estado, ficha de solo lectura y botón Suspender/Activar con confirmación (solo cambia `estado`).
- **Acceso web (v2.30):** en la ficha del negocio, "Activar / Quitar acceso web" con confirmación. Cambia solo `accesoWeb` y registra quién y cuándo. Funciona solo después de publicar las reglas v2.30 de `BACK`; con las reglas anteriores, el cambio se rechaza y el panel muestra el error.
- **Soporte:** filtrar por estado, responder (pasa a `respondido`) y cerrar.
- **Privacidad (RN-04):** el panel nunca lee subcolecciones de un negocio (clientes, eventos, catálogo, finanzas). Las reglas de `BACK/firestore.rules` lo bloquean.

## Puesta en marcha

1. `flutter pub get`
2. Crea `lib/firebase_options.dart` (no se versiona, AGENTS 9) con `flutterfire configure --project=eventaflex --platforms=web`, o copia la configuración web de `FRONT_MOVIL/lib/firebase_options.dart` dejando solo `web`.
3. Crea la cuenta del superadministrador con el script de `BACK` (ver `BACK/docs/superadmin.md`).
4. `flutter run -d chrome`

## Verificación

```powershell
flutter analyze
flutter test
flutter build web
```

Las pruebas de permisos con el token real (el superadmin administra negocios y Soporte, y recibe error al leer subcolecciones) están en `BACK`: `npm run test:b5`.

## Publicación (Firebase Hosting)

`firebase.json` publica `build/web`. Solo se despliega cuando la responsable del proyecto lo pide expresamente:

```powershell
flutter build web
firebase deploy --only hosting --project eventaflex
```

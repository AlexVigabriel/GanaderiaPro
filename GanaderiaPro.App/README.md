# GanaderíaPro · App

App de GanaderíaPro hecha en Flutter. El mismo código corre en el navegador, en Android y en iOS.

## Navegador

```
flutter run -d web-server --web-port=8090
```

La app usa la API en `http://localhost:5199`.

## Celular Android

En el celular, `localhost` es el propio teléfono, así que la app tiene que apuntar a la IP de la PC donde corre la API.

1. Levantar la API escuchando en la red, no solo en la PC:

   ```
   cd GanaderiaPro.Api
   dotnet run --urls http://0.0.0.0:5199
   ```

2. Ver la IP de la PC con `ipconfig` (por ejemplo `192.168.1.50`). La PC y el celular tienen que estar en la misma red Wi-Fi.
3. Compilar el APK con esa IP:

   ```
   flutter build apk --release --dart-define=API_URL=http://192.168.1.50:5199
   ```

4. Instalar `build/app/outputs/flutter-apk/app-release.apk` en el celular.

En el emulador de Android la PC se ve como `10.0.2.2`:

```
flutter run -d emulator-5554 --dart-define=API_URL=http://10.0.2.2:5199
```

Si el celular no conecta, el Firewall de Windows puede estar bloqueando el puerto 5199: hay que permitir `dotnet` en redes privadas.

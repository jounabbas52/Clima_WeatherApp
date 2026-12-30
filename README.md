# Clima

Flutter weather app for Android. The first launch opens Karachi. Tap the city or
search icon, enter at least two characters, submit and choose a result. Tap the
unit in the app bar to switch temperatures. Wind stays in km/h.

Weather and city search use [Open-Meteo](https://open-meteo.com/). The app
sends city queries and forecast coordinates to Open-Meteo. It does not request
device location. Time is local to the selected city. Precipitation percentages
are daily maximum probabilities. The last successful forecast stays visible
during a failed refresh in the same session. On restart you begin as a guest in Karachi. Log in again to restore your bookmarks and preferred units.

## Development

Use Flutter with Dart 3.10.7 or a compatible later 3.x SDK, Android SDK and
NDK 27.0.12077973. Run these commands from the project directory.

```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

Widget tests use a fake weather service. A network connection is required
to load forecasts on a device. Build a debug APK with
`flutter build apk --debug`.


## Accounts and sharing

Tap Log in or sign up and select New here? Sign up. Enter an email and matching
passwords (at least eight characters). Use the bookmark to save or remove a city.
Tap a saved city to load its forecast. Tap Log out to return to guest mode.
The share icon opens the Android chooser. You choose the destination.

This Android build requires Android 8 or later. A Flutter method channel connects
the account UI to Android private SharedPreferences. The app stores salted
PBKDF2 password verifiers, city lists and units locally. Email is a local
identifier. There is no email verification, password recovery or cloud sync.
Uninstalling or clearing data removes accounts. The native channel requires a
separate implementation for iOS.

## Android releases

For direct installation, download the APK from
[GitHub Releases](https://github.com/jounabbas52/Clima_WeatherApp/releases).
The AAB is for distribution through a store. Android cannot update a debug
installation using a release signed with a different key. Uninstalling the
debug app deletes local accounts and saved cities.

Release builds read the PKCS12 keystore from
`~/.android/clima-release/clima.p12` with alias `clima`. In the same private
directory, `key.properties` supplies `storePassword` for both the store
and key. Keep both files outside Git and back them up securely. Updates
require the original signing key. Debug builds do not require these files.

```sh
flutter build apk --release
flutter build appbundle --release
```

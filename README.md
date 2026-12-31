# Meva Market

Multilingual Flutter storefront with a demo catalog and an in-memory cart.

## Scope

Explore a mock catalog, filter products, open a product, choose a quantity and manage a cart. The interface supports Uzbek, Russian and English, with light and dark themes.

The form is a local profile, not authentication. Default builds show a demo review sheet. Only confirmation clears the cart.

## Optional order API

Run `cd backend && python3 -m unittest && python3 orders.py` with Python 3.11+. The SQLite service listens on 127.0.0.1:8080. Set ORDER_DB to choose the database path. For Android use a trusted HTTPS reverse proxy and build with `flutter run --dart-define=ORDER_URL=https://YOUR_HOST/orders`. The API accepts 1–99 units per item and recalculates prices including the 15,000 UZS delivery estimate. Keep backend PRICES aligned with lib/data/mock_data.dart.

Only product IDs, quantities, total and a random request ID leave the device. A retry of the same basket within the same open session reuses its key. A matching receipt clears the cart. No phone number, address, payment or dispatch is processed. This is a development service. Before exposing it publicly add authentication, rate limits, deployment monitoring and backups. Browser clients require a same-origin setup or an appropriate proxy.

## Manual check

Add one item from the catalog. Open the same product and add two more units. The cart should show a single row with three units. Open the product again and go back without adding it. The count should remain three.

The [home screen](lib/screens/home_screen.dart) awaits the selected quantity. The [main container](lib/screens/main_container_screen.dart) owns cart mutations.

## Run locally

Install Flutter with a Dart SDK matching [pubspec.yaml](pubspec.yaml). Start an emulator or connect a device, then run these commands from the project root.

```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

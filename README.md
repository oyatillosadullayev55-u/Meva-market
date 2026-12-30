# Meva Market

Multilingual Flutter storefront with a demo catalog and an in-memory cart.

## Scope

Explore a mock catalog, filter products, open a product, choose a quantity and manage a cart. The interface supports Uzbek, Russian and English, with light and dark themes.

The login form collects a name and phone number locally. Use sample data. Checkout clears the cart and displays a confirmation dialog. There is no server-side order, payment or identity verification.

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

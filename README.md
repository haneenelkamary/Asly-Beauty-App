# Asly Beauty

**Asly Beauty** is a Flutter skincare application that helps users explore skincare products, understand ingredients, and build personalized skincare routines.

The application combines product data from the public [Open Beauty Facts API](https://world.openbeautyfacts.org/) with locally stored products and user-managed content. It uses Dio for API communication and local storage for app data. No custom backend is required.

## Screenshots

### Home
![Home](screenshots/home.jpg)

### Explore Products
![Explore](screenshots/explore.jpg)

### Product Details
![Product Details](screenshots/product_details.jpg)

### My Routine
![My Routine](screenshots/routine.jpg)

### Discover
![Discover](screenshots/discover.jpg)

## Main Features

| Section | Description |
|---|---|
| **Home** | Search, featured products, recommendations, category shortcuts, active routine, favorites, and daily skincare tips. |
| **Explore** | Browse API and local products, search, filter, sort, pagination, pull-to-refresh, and loading/error/empty states. |
| **Product Details** | View product information, ingredients, benefits, warnings, favorites, comparisons, and related products. |
| **My Routine** | Complete a skin questionnaire, generate suggested morning and evening routines, and edit, reorder, and save routine steps. |
| **Discover** | Browse the ingredient library, manage favorites, and compare products. |
| **My Profile** | Manage a local profile, skin journal, language, and appearance settings. |
| **Local Admin** | Manage local products, edit API product information through local overrides, manage categories and ingredients, and control app data. |

### Additional Features

- Arabic and English localization with RTL/LTR support.
- Light, dark, and system themes.
- Responsive layouts for different screen sizes.
- Adaptive navigation.
- Hero animations and page transitions.
- Tajawal custom font.
- Local data persistence.

## Technologies and Packages

| Package | Purpose |
|---|---|
| `flutter` | Cross-platform application development. |
| `go_router` | Navigation, route parameters, data passing, and route guards. |
| `dio` | HTTP requests to the Open Beauty Facts API. |
| `flutter_riverpod` | Application state management and separation of UI from business logic. |
| `shared_preferences` | Persistent storage for simple settings. |
| `hive_ce` | Local structured data storage. |
| `hive_ce_flutter` | Hive integration with Flutter, including web support. |
| `flutter_localizations` | Arabic and English localization support. |

## Architecture

The project follows a feature-based folder structure:

```text
lib/
├── app/
│   ├── localization/
│   ├── theme/
│   ├── app.dart
│   ├── router.dart
│   └── app_shell.dart
├── core/
│   ├── constants/
│   ├── database/
│   ├── network/
│   ├── utils/
│   └── widgets/
├── features/
│   ├── admin/
│   ├── comparison/
│   ├── discover/
│   ├── explore/
│   ├── favorites/
│   ├── home/
│   ├── ingredients/
│   ├── journal/
│   ├── onboarding/
│   ├── products/
│   ├── profile/
│   └── routine/
├── models/
├── providers/
├── services/
└── main.dart

assets/
├── fonts/
└── images/

test/
```

### State Management

Riverpod manages application state. Screens interact with providers using `ref.watch`, `ref.read`, and related APIs.

Providers communicate with services and local data stores, keeping API and database operations outside the UI widgets.

### Data Storage

The application uses:

- **Hive CE** for structured local data such as products, favorites, routines, journal entries, and ingredients.
- **SharedPreferences** for simple settings such as language, theme, onboarding status, and the admin PIN.

Data is stored locally on the device or browser. It is not synchronized between different devices.

## API Integration

The application uses the public [Open Beauty Facts API](https://world.openbeautyfacts.org/) through Dio.

Main operations include:

- Browsing products.
- Searching products by keywords.
- Loading product details using barcodes.
- Pagination.
- Refreshing product information.
- Handling network errors and displaying retry options.

The application combines API products with locally curated products. Local admin edits to API products are saved as overrides instead of replacing the original API data.

## How to Run

Make sure Flutter is installed, then run:

```bash
flutter pub get
flutter run
```

To run on Chrome:

```bash
flutter run -d chrome
```

To build an Android release APK:

```bash
flutter build apk --release
```

The generated APK is located at:

```text
build/app/outputs/flutter-apk/app-release.apk
```

## Admin Dashboard

The local admin area is accessible through the profile section.

The initial demo PIN is `1234`. It can be changed from the admin dashboard.

**Note:** The PIN is intended only for demonstration purposes. It is stored locally and is not a production authentication system.

Admin features include:

- Adding, editing, deleting, and hiding local products.
- Editing API product information through local overrides.
- Managing product categories.
- Managing the ingredient library.
- Changing the admin PIN.
- Clearing the API cache.

## Routine Builder

The routine builder uses rule-based logic to suggest skincare steps based on the user's questionnaire answers and available product information.

It includes morning and evening routines, editable steps, product selection, reordering, and safety warnings.

Routine suggestions provide general skincare information only and are not medical advice.

## Testing and Verification

The project has been checked locally using Flutter tools:

| Command | Result |
|---|---|
| `flutter test` | All 27 tests passed. |
| `flutter analyze` | No issues found. |

The Android application was also installed and opened successfully on a physical Android device.

The final release APK should be rebuilt after any final changes before distribution.

## Credits

- Product data: [Open Beauty Facts](https://world.openbeautyfacts.org/) — ODbL.
- Font: Tajawal — SIL Open Font License.

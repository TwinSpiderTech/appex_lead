# Appex Field Force: Developer Guide

Appex Field Force (package `appex_lead`) is a Flutter app for field sales teams, built for Android and iOS. Field staff register leads ("Setups"), log interactions ("Visits"), capture geotagged photos and record their routes. Forms, dashboard tiles and many screen labels come from the server.

## Contents

1. [Tech stack](#tech-stack)
2. [Getting started](#getting-started)
3. [Build and release](#build-and-release)
4. [Project structure](#project-structure)
5. [Architecture](#architecture)
6. [Features](#features)
7. [Dynamic form engine](#dynamic-form-engine)
8. [Backend API](#backend-api)
9. [Local storage](#local-storage)
10. [Common tasks](#common-tasks)
11. [Quality checks](#quality-checks)
12. [Known issues](#known-issues)

## Tech stack

| Area | Choice |
| --- | --- |
| Framework | Flutter (Dart SDK `^3.8.1`) |
| State, routing, DI | GetX |
| Networking | Dio |
| Local data | `shared_preferences`, `sqflite` |
| Firebase | Core, Messaging, Firestore, Analytics |
| Location | `geolocator`, `geocoding`, `flutter_background_service` |
| Maps | `flutter_map` with OpenStreetMap tiles |
| Camera and images | `camera`, `image`, `flutter_image_compress`, `gal` |
| UI | `hugeicons`, `flutter_easyloading`, SF Pro font |

## Getting started

### Requirements

- Flutter stable with a Dart SDK that satisfies `^3.8.1`
- JDK 17 (Android Gradle Plugin 8.11.1, Gradle 8.14, Kotlin 2.2.20)
- Android SDK 36 and NDK `27.0.12077973`
- Xcode and CocoaPods for iOS (deployment target 15.6)

### Files that are not in the repository

Get these from a maintainer before the first build. Do not commit them.

| File | Purpose |
| --- | --- |
| `android/app/google-services.json` | Firebase config for Android |
| `ios/Runner/GoogleService-Info.plist` | Firebase config for iOS |
| `android/key.properties` | Signing keys: `storePassword`, `keyPassword`, `keyAlias`, `storeFile` |
| The keystore named in `storeFile` | Path is resolved from `android/app/` |

`android/key.properties` is needed even for debug builds, because `build.gradle.kts` reads it while configuring the project.

The Firebase project is `appex-trading` (see `firebase.json`).

### Run

```bash
flutter pub get
cd ios && pod install && cd ..   # iOS only
flutter run
```

### Select the backend

Set `Urls.env` in [`lib/utils/urls.dart`](lib/utils/urls.dart):

| Value | Host | Scheme |
| --- | --- | --- |
| `prod` (default) | `appex.twincloud.app` | HTTPS |
| `dev` | A temporary tunnel URL, which you must replace with your own | HTTP |

### Debug-only behaviour

Debug builds differ from release builds:

- The login screen has a **Dev Login** button.
- Login and registration skip form validation.
- The sidebar shows **Shared Prefs** and **Form Templates**.
- Pagination buttons on lead lists stay enabled.
- The device is not subscribed to the `all_users` push topic.

## Build and release

```bash
flutter build appbundle --release   # Android, Play Store
flutter build apk --release         # Android, direct install
flutter build ipa --release         # iOS
```

| Platform | Application ID | Where to change the version |
| --- | --- | --- |
| Android | `com.twinspider.appex_lead` | `versionCode` and `versionName` in `android/app/build.gradle.kts` |
| iOS | `com.twinspider.appexFieldForce` | `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION` in the Xcode project |

The `version` field in `pubspec.yaml` does not control either platform.

Android targets SDK 36 with a minimum of SDK 24.

On launch the app asks the server for the latest version of its platform. If the server version is newer, an update sheet appears. When `app_status` is `mandatory_update`, the user cannot dismiss it.

## Project structure

```
lib/
├── main.dart          App entry, Firebase and service setup, global singletons
├── component/         Reusable widgets (app bar, drawer, inputs, dropdowns, tables)
├── controller/        GetX controllers, one folder per feature
├── model/             FormModel, LeadModel, NotificationModel
├── service/           API client, SQLite, notifications, Firestore flags
├── utils/             URLs, routes, auth session, helpers, validation
└── view/              Screens, one folder per feature
```

Native Android code is in `android/app/src/main/kotlin/com/twinspider/appex_lead/`.

## Architecture

The app is layered as `view` → `controller` → `service`.

**Global singletons** are declared in `main.dart`:

| Name | Type | Use |
| --- | --- | --- |
| `api` | `ApiServices` | All HTTP calls |
| `colorManager` | `ColorManager` | Colors, logo, light and dark theme |
| `services` | `NotificationService` | Push and local notifications |

**State** uses both GetX styles: reactive values (`.obs` with `Obx`) and manual `update()` with `GetBuilder`. Match the style of the file you are editing.

**Navigation** uses named routes from [`lib/utils/app_routes.dart`](lib/utils/app_routes.dart) for a few screens and `Get.to(() => Screen())` for most.

### Startup sequence

1. `main()` initializes Firebase, the notification channel and the background tracking service.
2. It registers `ColorManager`, `NotificationController`, `RouteController` and `DashController`.
3. It locks the app to portrait and runs `GetMaterialApp`.
4. After the first frame, it requests notification permission and sends the FCM token to the server.
5. `SplashScreen` checks for updates and requests iOS tracking permission. After 3 seconds it opens `Dashboard` if a session token exists, otherwise `LoginScreen`.

## Features

### Authentication

- Email and password login and registration ([`auth_controller.dart`](lib/controller/auth_controller.dart)).
- The session token and email are stored by `AuthService`. The Dio interceptor adds the token to requests.
- Two Firestore flags in document `App/config` control the UI: `can_register` shows the Register link, and `can_delete` shows **Delete Account** in the sidebar.

### Server-driven dashboard and sidebar

`DashController.loadDashboard()` calls `business/dashboard` and reads:

| Response key | Controls |
| --- | --- |
| `homescreen.welcome` | Header title and subtitle |
| `homescreen.tickets` | Dashboard tiles, in the order the server sends them |
| `homescreen.list_items.upcoming_interactions` | Heading of the upcoming follow-ups list |
| `sidebar.main_menu` | Sidebar section title, item labels and order |
| `sidebar.draft_menu` | Draft section title, item labels and order |

Supported tile keys: `add_lead`, `add_interaction`, `my_leads`, `my_interactions`, `draft_leads`, `draft_interactions`, `route_tracking`.

Supported main menu keys: `all_leads`, `my_leads`, `my_interactions`, `pending_visits`, `complated_leads`, `route_tracking`. The spelling `complated_leads` is intentional in the code; `completed_leads` and `pending_visit` are accepted as aliases. **Route Tracking** appears in the menu only when the server sends it.

Labels are cached in preferences. Tiles are cached for use when the request fails.

### Leads ("Setups")

| Screen | Content |
| --- | --- |
| `LeadScreen` | Tabs for due today, upcoming and overdue |
| `PendingVisitsScreen` | Leads with `ownership_status=physical_verification_pending` |
| `LeadHistory` | All leads, or completed leads only |
| `LeadDetailsLayout2` | Lead details, follow-up timeline, add interaction |

Lists are paginated, filter by date range and search on the server. Search runs 500 ms after typing stops, for 3 or more characters or an empty field. The logic is in [`lead_controller.dart`](lib/controller/lead/lead_controller.dart).

### Interactions ("Visits")

`InteractionScreen` lists interactions with search, date filters and load-more. `InteractionForm` creates one, either from the dashboard or from a lead. `InteractionFormController` mirrors `GenericFormController`, so **a fix in one usually belongs in the other**.

### Drafts

A lead or interaction form can be saved as a draft and resumed later. Drafts exist only on the device and are deleted after a successful submission.

### Camera

`CameraScreen` and [`camera_controller.dart`](lib/controller/camera/camera_controller.dart):

1. Take the photo at medium resolution.
2. Read the location and reverse-geocode it.
3. Draw a card on the image with address, coordinates, time and user name.
4. Compress the result to under 1 MB.

When used inside a form, processing continues in the background and the field updates when it finishes. A capture also refreshes the form's GPS and `captured_at` values.

### Route tracking

The user starts and stops tracking in **Settings**.

- `RouteController` runs a `flutter_background_service` foreground service. It records a point about every 10 metres into SQLite.
- If tracking was on and the service is not running at launch, it restarts.
- `RouteHistoryScreen` lists routes and `route_map.dart` plots them.
- Upload is manual: **Sync All** posts each completed, unsynced route to `business/route_tracking/sync`.

The Kotlin `LocationTrackingService` and its Dart wrapper `NativeLocatorService` are a second implementation that nothing currently calls.

### Push notifications

- Foreground, background and terminated messages are handled in `notificaion_services.dart` and `main.dart`.
- Received messages are saved locally and shown on the notifications screen.
- Recognized data keys: `notification_id`, `title`, `body`, `type`, `route`, `content_type`, `content_url`, `extra_param`.
- `route` must be a named route from `AppPages`. Tapping the notification opens it and clears the navigation stack.
- Android channel ID: `high_importance_channel`.

### Theming

`ColorManager` holds the palette and light and dark themes. The choice is stored under `isDarkTheme`. Use `colorManager` colors instead of hard-coded values.

## Dynamic form engine

The server describes each form in JSON. The app renders it with `GenericFormFieldWidget` ([`form_field_widgets.dart`](lib/view/form/form_field_widgets.dart)) and parses it with [`form_model.dart`](lib/model/form_model.dart).

### Flow

1. Fetch the template from a `get_form_template` endpoint. Opening a form always tries the network first and falls back to the cached copy.
2. Parse it into `FormModel`, keeping the order of fields and groups.
3. Fill defaults and auto-generated values.
4. Render, then validate on submit.
5. Post multipart form data to the template's `submission_url`, wrapped in `business_lead` or `business_interaction`.

### Template example

```json
{
  "title": "New Setup",
  "submission_url": "/api/v1/business/leads",
  "form_fields": [
    {
      "field_name": "business_name",
      "field_text": "Business Name",
      "field_type": "string",
      "field_required": true,
      "field_config": { "placeholder": "Enter name", "max_length": 80 }
    },
    {
      "group_title": "Visit",
      "fields": [
        { "field_name": "location", "field_type": "gps", "field_auto_generated": true },
        { "field_name": "shop_photo", "field_text": "Shop Photo", "field_type": "camera" }
      ]
    }
  ]
}
```

### Field types

| `field_type` | Renders as | Notes |
| --- | --- | --- |
| `string`, `email`, `phone` | Single-line input | |
| `text` | Multi-line input | |
| `select`, `dropdown`, `select_with_add`, `select_or_auto` | Searchable dropdown | `field_options` as a list, or a map of value to label |
| `creatable_dropdown` | Dropdown that accepts a new value | |
| `date` | Date picker | Stored as text |
| `datetime` | Date and time picker | Stored as `dd MMM, yyyy - hh:mm a` |
| `checkbox`, `checkbox_group` | Checkbox list | `field_options` must be a **map** |
| `gps` | Read-only location | `{latitude, longitude, position}` |
| `camera` | Photo capture | Uploaded as a file |

Unknown types render as a text input.

### Field properties

| Property | Meaning |
| --- | --- |
| `field_required` | Always required |
| `required_condition` | Required when a condition is true (must be an object) |
| `field_visibility` | `hidden` or `1` hides the field |
| `field_editable` | `false` makes it read-only |
| `field_auto_generated` | Fills `datetime` and `gps` values automatically |
| `field_default` | Initial value |
| `field_config` | `placeholder`, `message`, `min_length`, `max_length`, `regax`, `min_date`, `max_date` |

`min_date` and `max_date` are **day offsets from today**. The defaults are 0 and 30, so past dates cannot be picked unless `min_date` is negative.

If a form has a `camera` field, GPS is filled after a photo is taken. Otherwise it is fetched when the form opens.

### Conditional requirements

```json
{
  "_and": [
    { "person_designation": { "not_equal": "none" } },
    { "_or": [
      { "priority": { "in": ["High", "Urgent"] } },
      { "status": "verified" }
    ] }
  ]
}
```

Operators: `equal`/`eq`, `not_equal`/`neq`, `in`, `not_in`, `contains`, `not_contains`. A bare value means `equal`. Values are compared as strings.

## Backend API

The base URL is `https://<host>/api/v1`. Endpoints are listed in `urls.dart`.

Every request sends:

| Header | Value |
| --- | --- |
| `App-Ref` | `trading` |
| `App-Type-Ref` | `field_force_app` |
| `Device-Id` | Platform device identifier |
| `Authorization` | `Bearer <token>`, when logged in |

| Method and path | Purpose |
| --- | --- |
| `POST authenticate` | Log in |
| `POST authentication/signup` | Register |
| `DELETE authentication/logout` | End the server session |
| `PATCH authentication/disable_user` | Delete account |
| `GET business/dashboard` | Dashboard and sidebar setup |
| `GET business/leads` | Lead lists (`page`, `lead_status`, `search`, `start_date`, `end_date`) |
| `GET business/leads/get_form_template` | Lead form |
| `GET business/interactions/get_form_template` | Interaction form |
| `POST business/route_tracking/sync` | Upload a route |
| `PUT associations/dashboard/update_device_token` | Register the FCM token |
| `GET app_config/get_app_version?app_name=` | Update check (`android_app` or `ios_app`) |

Success is signalled by `status: 200` or `response_status: "success"`. Lists return rows in `data.table_record`, the detail URL in `data.detail_endpoint`, and paging in `meta.next_page` and `meta.total`.

## Local storage

| Store | Key or table | Content |
| --- | --- | --- |
| Preferences | `session_token`, `user_email`, `user_name` | Session |
| Preferences | `form_draft_*`, `interaction_draft_*` | Drafts |
| Preferences | `template_cache_*`, `interaction_template_cache_*` | Form templates |
| Preferences | `dashboard_tickets`, title keys | Dashboard cache |
| Preferences | `notificaion_list` | Notification history |
| Preferences | `isDarkTheme`, `is_tracking_manual_enabled` | Settings |
| SQLite `route_tracking.db` | `routes`, `route_points` | Recorded routes |

Logout removes only the token and email. Drafts, caches and routes stay on the device.

## Common tasks

**Add a screen.** Create it under `lib/view/<feature>/`. To open it from a notification, also add a route in `app_routes.dart`.

**Add an API call.** Add the URL to `urls.dart` and a method to `ApiServices`. Include the `https://` scheme and handle 401.

**Add a field type.** Add a `case` in `GenericFormFieldWidget`. Check `getFormData()` in **both** form controllers if the value needs special upload handling.

**Add a sidebar item.** Handle its key in `_buildMainMenuItem` in `custom_drawer.dart`, and add it to the allowed keys in `DashController.loadDashboard()`.

**Add a dashboard tile.** Add its key to `gridItems` in `dashboard.dart`. The server must only send keys that exist there.

## Quality checks

```bash
flutter analyze
flutter test
```

Current state:

- `flutter analyze` reports about 300 issues, all warnings and info, mostly existing lint and deprecations.
- `flutter test` fails. `test/widget_test.dart` is still the default counter test. There is no real test coverage yet.

## Known issues

Found by reading the code. Fix or confirm these before relying on the affected behaviour.

| Issue | Effect | Where |
| --- | --- | --- |
| `logoutUser()` clears the key `token`, but the session is stored as `session_token` | An expired session (401) or a deleted account does not clear the session or, on 401, return to login | `helpers.dart`, `constants.dart`, `auth_service.dart` |
| Sidebar **Logout** does not call the logout endpoint | The server session stays active | `custom_drawer.dart` |
| The device token URL has no `https://` | The FCM token update is likely to fail | `ApiServices.updateDeviceToken` |
| `field_visibility` is converted to a string when parsed | Conditional (object) visibility does not work | `form_model.dart` |
| The input widget reads `regax`; submit validation reads `regex` or `regax` | A `regex` key is checked only on submit | `form_field_widgets.dart` |
| **Delete Account** in Settings ignores `can_delete` | The flag hides only the sidebar entry | `app_settings.dart` |
| No offline handling | `ConnectionManagerController` and the no-internet screen are unused | `controller/`, `view/internet/` |
| Background tracking uses Android-specific settings | Reliability on iOS is unverified | `route_controller.dart` |
| Dev login credentials are hard-coded | They are in source control, although the button is debug-only | `login.dart` |
| Tokens and form data are logged | Sensitive data can appear in device logs | Services and controllers |
| "Form Templates" uses `business/interaction/` (singular) | That debug screen may not load the interaction form | `forms.dart` |

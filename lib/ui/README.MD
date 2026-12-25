# UI Layer (`lib/ui/`)

## Responsibility

The UI layer contains the screens and reusable presentation components for SplitSplit. It renders the app's group, expense, repayment, roommate, currency, AI, and shopping features, and connects user actions to navigation and application state.

## Directory structure

- `screens/`: Route-level screens. See [screens/README.md](screens/README.md) for the screen inventory and the UI/data flow.
- `widgets/`: Shared components and formatting helpers used by screens. See [widgets/README.md](widgets/README.md) for details.

## Application flow

`lib/app_router.dart` maps URLs to screens, supplies route parameters, and often reads Riverpod state to provide screen data and callbacks. Screens validate user input where appropriate and use providers or callbacks to request changes. Shared visual components and formatting helpers live in `widgets/`.

## Backend and persistence boundary

Backend configuration is outside the UI layer. When Supabase is configured, `lib/main.dart` initializes it and installs Supabase-backed provider overrides; authentication, group membership, and shared group data are coordinated through the data and state layers. Without that configuration, the app uses its local/demo data path. Some data, including app preferences, the shopping checklist, and saved AI insights, remains local. UI screens should use the existing provider/state interfaces rather than access Supabase directly.

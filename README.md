# InSafeHands

Flutter mobile app (Android & iOS) for IN Safe Hands / EHS.

UI and colors follow the **Auth0App** React Native app (`displayName: InSafeHands`).

## Location

```
InSafeHandsWebApp/InSafeHands
```

## Brand colors (Auth0App)

| Token | Hex |
| --- | --- |
| Primary yellow | `#fee236` |
| Brand blue | `#18509d` |
| Card gray | `#e9e9e9` |
| Input fill | `#fef8cc` |

## API

Base URL hosts are defined in `lib/config/app_config.dart`. The **active** host
is chosen at runtime via `ApiEnvironment` (sign-in toggle + SharedPreferences).

| Item | Purpose |
| --- | --- |
| `AppConfig.defaultUseProductionApi` | Default when no preference stored (`true` = production) |
| `AppConfig.apiBaseUrlDev` | Dev / EHS Test Site |
| `AppConfig.apiBaseUrlProd` | Production |
| `ApiEnvironment.instance.apiUrl` | Active root used by `ApiService` |
| Sign-in card toggle | Compact **API: Dev / Prod** switch at the bottom of the login card |

Dev:

```
https://unmgk76c52gzabgnonvcfufaim0tsxfq.lambda-url.us-east-1.on.aws/api/
```

Production:

```
https://6i7lebgnkebjopmhk2ffohosza0vsolq.lambda-url.ap-south-1.on.aws/api/
```

Preference key: `useProductionApi` in SharedPreferences (survives logout).
Switching env on the sign-in screen clears any mid-flow Microsoft OAuth session
so **Enter To System** always hits the selected API.

All network calls go through `ApiService`, which prefixes endpoint paths with
`ApiEnvironment.instance.apiUrl`.

## Auth0 login (Android) — matches Auth0App

Config lives in `lib/config/app_config.dart`:

- `useMicrosoftOAuth` — enable Auth0App-style LogIn → Enter To System
- Auth0 domain / client ID from Auth0App (`siemens-00198.eu.auth0.com`)
- Native redirect (same as Auth0App):
  `com.auth0.auth0://siemens-00198.eu.auth0.com/android/com.auth0/callback`

Sign-in flow:

1. **LogIn** — Auth0 Universal Login in Chrome Custom Tabs (`flutter_appauth`); may show Microsoft as an Auth0 connection
2. App returns to the login screen with **Enter To System**
3. **Enter To System** — EHS `User/WebLogin` with OAuth email → dashboard

### Portal notes

- **No Azure App Registration change** is required for this native flow — Auth0App already registers the callback above on Auth0 client `jXlkKa6TbzJ9la07Bu4BGwbChEcFAoc3`.
- Do **not** use the MobileWeb SPA redirect `https://ehs.mobile.../sign-in` (Azure client `d54829e1-...`) — that caused the black screen / `AADSTS50011` mismatch.

## Run

```bash
cd InSafeHands
flutter pub get
flutter run
```

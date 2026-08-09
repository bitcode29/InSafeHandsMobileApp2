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

Base URL is configured in one place:

`lib/config/app_config.dart` → `AppConfig.apiBaseUrl`

Current value:

```
https://unmgk76c52gzabgnonvcfufaim0tsxfq.lambda-url.us-east-1.on.aws/api/
```

All network calls go through `ApiService`, which prefixes endpoint paths with that base URL.

## Run

```bash
cd InSafeHands
flutter pub get
flutter run
```

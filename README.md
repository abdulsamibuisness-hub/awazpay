# AwazPay (آواز پے) — Urdu Payment Soundbox

A Flutter + Android Native **Payment Soundbox / Voice Alert** app that automatically announces incoming Pakistani e-wallet, Raast, Bank app, and SMS payments in **Urdu** (`ur-PK`).

## Supported Wallets & Sources
- **JazzCash** (`com.techlogix.mobilinkcustomer`, `com.jazzcash.merchant`, `8558` SMS)
- **Easypaisa** (`pk.com.telenor.phoenix`, `pk.com.telenor.easypaisamerchant`, `3737` SMS)
- **SadaPay** (`com.sadapay.app`)
- **NayaPay** (`com.nayapay.app`)
- **Raast** (incoming instant transfers)
- **Bank Apps & SMS** (Meezan, HBL, UBL, Bank Alfalah, MCB, Allied Bank, Faysal, Askari, Zindigi, UPaisa, Bank AL Habib, Standard Chartered, and custom user-added packages/keywords)

## Key Features
- **Works in Background (Android):** Uses native Kotlin `NotificationListenerService`, `SmsPaymentReceiver`, and Android `TextToSpeech` directly so payments are announced even when the app is closed or the phone screen is locked.
- **Smart Urdu Announcements:** Speaks natural Urdu phrases (e.g., `جاز کیش پر Ali Raza سے 1500 روپے وصول ہوئے`) with optional alert chime, auto volume boost, repeat mode (1x/2x), and adjustable speech rate.
- **Noise & Security Protection:** Blocks OTP codes, login alerts, failed messages, outgoing debits, and promotional offers. Deduplicates notifications and SMS arriving for the same payment.
- **100% Offline & Private:** Payment notifications and SMS never leave the device. History and settings are stored locally in `SharedPreferences`.

## Running & Building
```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

## One-Time Android Setup (After Installing)
1. **Notification Access:** Allow AwazPay in Android *Notification access* settings.
2. **Urdu Voice (TTS):** Ensure Google Speech Services has the **Urdu (Pakistan)** voice pack downloaded.
3. **SMS Permission (Optional):** Grant SMS access to catch bank/wallet SMS alerts (`8558`, `3737`, bank sender IDs).
4. **Battery Optimization:** Set AwazPay to *Unrestricted* so Android does not pause the background listener.

> **Note on iOS:** Apple does not allow third-party apps to read notifications from other apps. On iOS, AwazPay runs in Simulator / SMS Parser Tester mode.

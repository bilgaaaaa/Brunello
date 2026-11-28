# Brunello 🐾

A shared diary for two pet parents. Each parent taps what the pet did (food, poo, pee, a walk, a health note, a photo) and the other parent gets a notification written in the pet's own voice: *"Mama, I made a good poo! 💩✨"*. It also keeps track of what each parent spends on the pet and who owes whom.

There is no chat, on purpose. The app only carries the pet's updates.

## What is in this repository

| Folder | What it is |
| --- | --- |
| `Brunello/` | The iOS app (SwiftUI, iOS 17+) |
| `Brunello.xcodeproj/` | The Xcode project; open this to run the app |
| `supabase/migrations/` | The database: tables, access rules, invite codes, expenses |
| `supabase/functions/notify-parent/` | The server function that sends the push notification |
| `simulation/` | A clickable two-phone demo of the app that runs in a browser |
| `tests/` | Backend checks that run on Linux with Docker |

## How the app works

- **Two parents, one pet.** The first parent adds the pet and gets a six-character invite code. The second parent joins with that code. After that the code stops working, so nobody else can get in.
- **Name and nickname.** Each parent has a name (shown to the other parent in the diary) and a nickname (what the pet calls them in notifications).
- **Two taps to log.** Tap a kind, tap how it went. The entry lands in both diaries and the other parent is notified.
- **Day by day.** The Today tab counts meals, poos, pees and walks for the day and lets you step back through earlier days.
- **Photos.** Photos go into the diary and into a shared album.
- **Money.** Either parent adds an expense (amount and category) and chooses how it is shared: half each, the other parent pays it all, not shared, or any other amount. The Money tab shows who owes whom, and the parent who owes can record paying it back.
- **Dogs and cats.** Cats get a Play button where dogs have Walk.

## Running the app

You need a Mac with Xcode 16.3 or newer. The app is already connected to its Supabase project (`Brunello/App/AppConfig.swift`), where the database and the notification function are installed.

1. **One switch in Supabase.** Open the project in the Supabase dashboard, go to **Authentication > Sign In / Providers** and turn on **Allow anonymous sign-ins**. The app signs each phone in silently; who gets in is decided by the invite code.
2. **Run it.** Open `Brunello.xcodeproj`, select the Brunello target, open **Signing & Capabilities** and choose your team. Pick an iPhone simulator or your phone and press Run.

### Notifications

1. In the Apple Developer site, open **Certificates, Identifiers & Profiles > Keys**, create a key with **Apple Push Notifications service (APNs)** enabled and download the `.p8` file. Note its Key ID and your Team ID.
2. In the Supabase dashboard, open **Edge Functions > Secrets** and add four secrets: `APNS_KEY_ID`, `APNS_TEAM_ID`, `APNS_BUNDLE_ID` (the app's bundle identifier, `com.bilgaaaaa.brunello` unless you change it) and `APNS_PRIVATE_KEY` (the full text of the `.p8` file).

Until those secrets are set the app works normally, just without notifications.

### Sharing it through TestFlight

The **TestFlight** workflow (`.github/workflows/testflight.yml`) builds the app for iPhone and uploads it, so no Mac is needed. It is started by hand from the repository's **Actions** tab. It needs a one-time setup:

1. **Register the app's identifier.** On developer.apple.com open **Certificates, Identifiers & Profiles > Identifiers**, add an **App ID** with the bundle ID `com.bilgaaaaa.brunello` and tick **Push Notifications**.
2. **Create the app.** On appstoreconnect.apple.com open **Apps**, add a **New App** for iOS and choose that bundle ID. The name must be unique on the App Store; the name on the phone stays "Brunello".
3. **Create an API key.** In App Store Connect open **Users and Access > Integrations > App Store Connect API**, generate a team key with **Admin** access and download the `.p8` file. Note the **Key ID** and the **Issuer ID**.
4. **Add four secrets** in the GitHub repository under **Settings > Secrets and variables > Actions**: `APP_STORE_CONNECT_KEY_ID`, `APP_STORE_CONNECT_ISSUER_ID`, `APP_STORE_CONNECT_PRIVATE_KEY` (the full text of the `.p8` file) and `APPLE_TEAM_ID` (the ten characters under **Membership details** on developer.apple.com).
5. **Run the workflow.** It first checks the four secrets and stops with a plain message when one is missing or badly pasted. A few minutes after it finishes, the build appears in the app's **TestFlight** tab in App Store Connect.
6. **Add the testers.** In the **TestFlight** tab, add yourself and the other parent, then install the app from the TestFlight app on the iPhone. An **internal** tester gets the build straight away but must first be invited to your team under **Users and Access**. An **external** tester only needs an email or a link, but Apple reviews the first build before they can install it.

Before anyone opens the app, make sure **Allow anonymous sign-ins** is on in Supabase (step 1 of *Running the app*); with it off, every phone stops at "Can't reach the diary".

The first parent to open the app adds the pet and sends the invite code; the second one joins with it.

### Using your own Supabase project

Run `supabase/migrations/20261125000000_brunello_schema.sql` in the project's SQL editor, deploy the function with `supabase functions deploy notify-parent --no-verify-jwt` (the function checks the caller's session itself), turn on anonymous sign-ins, and put the project's URL and publishable key in `Brunello/App/AppConfig.swift`.

## Naming used everywhere

The app, the database, the server function and the simulation use the same words:

| Word | Meaning |
| --- | --- |
| `pet` | The dog or cat |
| `parent` | One of the two people; has a `name` and a `nickname` |
| `entry` | One diary line; has a `kind` and a `detail` |
| `kind` | `food`, `poo`, `pee`, `walk`, `play`, `health`, `photo` |
| `detail` | How it went, for example `good`, `half`, `long` |
| `voiceLine` | The sentence the pet says for an entry |
| `expense` | Money a parent spent on the pet; has a `category`, `amountCents` and `owedCents` (the part the other parent owes the payer) |
| `category` | `food`, `vet`, `medicine`, `grooming`, `toys`, `other`, or `settle_up` for paying the other parent back |

The pet's sentences live in two places that must stay in step: `Brunello/Models/EntryKind.swift` (diary) and `supabase/functions/notify-parent/petVoice.ts` (notifications, including the ones about money).

## Checks

- **iOS build** (`.github/workflows/ios-build.yml`) compiles the app with Xcode on every change.
- **Backend checks** (`.github/workflows/backend-checks.yml`) run `tests/run.sh`: the database access rules are tried by three people (two parents and a stranger), then the app's real data code runs end to end against a local stand-in for Supabase, including the notification function with a fake Apple server.

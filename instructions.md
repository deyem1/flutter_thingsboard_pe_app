**Project:** Hybreak module inside ThingsBoard PE Flutter app
**Owner:**  (Bohr)written by Abdulrahman
**Scope:** Replace Alarms with Hybreak; provide Home + NFC + QR + Valve features using TB theme.

## 1) Design & Theming

* **Use TB theme**: inherit existing colours/typography.
* **Hybreak accent palette** (in order of preference):

  * Primary: `#ADFF2F` (Lime Green)
  * Alternates: `#B2EC5D`, `#F0E68C`, `#0095FD`
* **Central style knobs (single place to tweak later):**

  * `HybreakTheme`

    * `spacing`: xs=4, sm=8, md=12, lg=16, xl=24
    * `radii`: sm=8, md=12, lg=16
    * `shadow`: elevation levels (none | soft | medium | strong)
    * `fonts`: `h1`, `h2`, `body`, `mono` (sizes & weights)
    * `colours`: `primary`, `primaryAlt`, `canvas`, `card`, `text`, `muted`
* **Responsive**: all pages scrollable; cards wrap on tablet.

## 2) Navigation & Structure

Place all code under `lib/modules/hybreak/` (keep the TB app clean):

```
lib/modules/hybreak/
  home/hybreak_home_page.dart          # scrollable card grid
  nfc/hybreak_nfc_page.dart            # Tab container (Read | Write)
  nfc/tabs/hybreak_nfc_read_tab.dart   # read UI + logic (animations, copy)
  nfc/tabs/hybreak_nfc_write_tab.dart  # vertical form, variable-friendly fields
  qr/hybreak_qr_scan_page.dart         # QR add/claim/provision flow
  valve/hybreak_valve_test_page.dart   # manual test actions
  valve/hybreak_valve_commission_page.dart # guided commissioning
  shared/hybreak_theme.dart            # central style knobs (see §1)
  shared/hybreak_strings.dart          # labels, titles
  shared/hybreak_routes.dart           # names/paths
  shared/hybreak_models.dart           # DTOs for NFC/valve payloads
  shared/hybreak_state.dart            # simple state container (placeholder)
  README.md
  data_contract.md
```

## 3) Pages (MVP behaviours)

### Hybreak Home

* **Cards** (drop shadow, rounded corners, ripple, accessible hitboxes):

  1. **NFC Read**
  2. **Scan QR Code**
  3. **Test Valve Function**
  4. **Commission Valve**
* Cards navigate to their pages via named routes (see `hybreak_routes.dart`).

### NFC Page

* **Tabs**: “Read” and “Write”.
* **Read Tab**:

  * Lottie states:

    * Searching: `https://lottie.host/7809b48b-b525-4071-a973-e9cb69b7250e/08Ibw1twUg.lottie`
    * Success:   `https://lottie.host/a54d203e-cdb8-4fd6-a5df-c0955efc7ae7/GVI8IxCP4h.lottie`
    * Fail:      `https://lottie.host/276a04e2-7138-4e65-b482-bdb481ec25c0/9pr62y48vi.lottie`
  * Show **before/after** NDEF content (last read vs current read).
  * Monospace panel for raw text; **“Copy to clipboard”** action + snackbar.
* **Write Tab**:

  * Vertical form fields for: I1..I5 (see data\_contract.md).
  * Fields must accept manual input **and** programmatic assignment (from TB device attributes).
  * Primary action: **Write to Tag**; secondary: **Validate** (optional).

### QR Scan

* Launch TB’s QR scanner flow (use the app’s existing scanner).
* Decode host + provision/claim parameters and navigate to device details (as TB currently does).

### Valve Test / Commission

* **Test**: provide safe, minimal test actions (e.g., simulate trip, read counters).
* **Commission**: step-by-step checklist; final step writes config to NFC (uses Write tab logic).

## 4) State Management

* MVP: keep local state with small shared container (`hybreak_state.dart`) exposing:

  * `lastReadText` (String), `lastReadAt` (DateTime)
  * `writeForm` (I1..I5 values)
* Future: pluggable to Provider/Riverpod without touching UI (keep controller boundaries).

## 5) Assets

* Lottie: **URL-based** for now (as provided).
* TODO (later): add local Lottie files in `/assets/lottie/` and wire in `pubspec.yaml`.

## 6) Platforms & Build

* **Android only (MVP)**.

* **minSdkVersion = 26** (TB repo constraint).
* Add NFC + Camera permissions if not already present.
* Keep **one** active NFC session at a time; disable buttons whilst busy.

## 7) Error Handling & UX

* Use TB snackbars/toasts for:

  * Read success/failure
  * Write success/failure
  * Copy to clipboard
* Show actionable messages (e.g., “Tag not NDEF-capable”, “Hold steady near tag”).

## 8) Testing (MVP)

* Devices: 1× Samsung (Android 13/14), 1× Pixel (Android 14).
* NFC: Read → change → Write → Read (verify before/after diff).
* QR: Scan valid TB QR → device appears/claimed.
* Visual: cards render correctly on small and large screens; tabs scroll.

## 9) Rollback

* Hybreak replaces Alarms via the same route. To rollback, switch the route builder back to `AlarmPage()`, and revert nav icon/label.



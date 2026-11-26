# 💎 HUID & Tunch Print Pro

> **Gold & Silver BIS Hallmarking, HUID Tag Printing, Native Offline Voucher OCR & Party Billing Software**  
> *Developed & Secured by iSecure Systems (+91 9326770568 | isecuredeveloper@gmail.com)*

[![Flutter](https://img.shields.io/badge/Flutter-3.47.9-blue.svg)](https://flutter.dev)
[![Platform](https://img.shields.io/badge/Platform-Windows%20%7C%20Android-green.svg)](https://github.com/Sneckwiper98/HuidTunchPro/releases)
[![Offline First](https://img.shields.io/badge/Architecture-100%25%20Offline%20SQLite-brightgreen.svg)]()
[![License](https://img.shields.io/badge/License-Proprietary%20Enterprise-gold.svg)]()

---

## 🌟 Key Capabilities

### 1. 🖨️ Jewelry Thermal Label Printing
- Direct TSPL raw spooling to desktop thermal printers (TSC TE244, Zebra, Citizen, Godex, TVS).
- **4 Standard Retail Presets**:
  - `50 x 12 mm` Standard Dumbbell / Butterfly Jewelry Label
  - `60 x 14 mm` Large Tag (Prominent Ornament Type & Center Name)
  - `40 x 10 mm` Micro Label (Rings & Studs)
  - `75 x 10 mm` Long Tail Label (Chains & Bangles)
- **1D Barcode & 2D QR Code Switcher**:
  - Encodes strictly the 6-character BIS alphanumeric HUID payload.
  - Label flap displays: Center Name, Ornament Type (Ring/Chain/etc.), S.No, Gross Weight, and HUID text.

### 2. 📄 Native Offline BIS Delivery Voucher OCR
- Built-in Windows Native OCR (`Windows.Media.Ocr` & `Windows.Data.Pdf`) for 100% offline accuracy.
- Automatically captures:
  - Jeweler Name & Shop Name
  - BIS Delivery Voucher Number
  - Material Category (`GOLD` / `SILVER`)
  - Date & Time of Voucher
  - Complete **Accepted Items Details Table** (S.No, Item Name, Quantity, 6-character HUID, Tag ID, Gross Weight).
- 1-Click **"Import Voucher & Print Labels"** or manual text paste fallback.

### 3. 🧾 Party Billing & GST Tax Invoicing
- **Unbilled Lots Management**: Auto-tracks unbilled inward lots per jeweler party.
- Multi-select lot billing to create consolidated tax invoices.
- **Tax Breakdown**:
  - Configurable Rate per piece / tag (default ₹45.00/pc).
  - Subtotal (Taxable Value), CGST @ 9%, SGST @ 9%, Round Off, Grand Total.
  - Indian Rupees Number-to-Words formatting.
- **Printable A4 GST Tax Invoice**: Complete with BIS Assaying & Hallmarking Centre headers, Jeweler GSTIN, and Authorized Signatory blocks.
- **Invoice History & Status**: 1-click toggle between `PAID` (green) and `PENDING` (red), plus instant PDF reprint.

### 4. 🔐 Dual-Mode Security & User Management
- **Role-Based Access Control**:
  - **Operator**: Inward lot management, HUID mapping, and thermal tag printing.
  - **Center Admin**: Full station access, party billing, tax invoicing, staff creation, and center settings.
  - **Master Developer**: Proprietary console for multi-center deployment and licensing.
- **Master Developer Dashboard (`iSecure Systems`)**:
  - Hardware ID (HWID) machine locking.
  - License Key Generator (`IS-2026-XXXX-XXXX-LIFETIME`).
  - License Tiers: Lifetime Enterprise, 1-Year Subscription, 30-Day Trial.
  - Feature Flags: Silver Hallmarking toggle, Tunch / XRF Assaying module toggle, Tally Prime auto-sync toggle, Multi-terminal Cloud Supabase sync toggle.
  - Factory Reset utility for clean client center handovers.

---

## 🚀 Getting Started

### Windows Installation
1. Download `HUID-Tunch-Print-Pro-Windows-v1.0.0.zip` from [Releases](https://github.com/Sneckwiper98/HuidTunchPro/releases).
2. Extract the ZIP folder to any desired location (e.g. `C:\HuidTunchPro`).
3. Run `huid_print.exe`.

### Android Installation
1. Download `HUID-Tunch-Print-Pro-Android-v1.0.0.apk` from [Releases](https://github.com/Sneckwiper98/HuidTunchPro/releases).
2. Tap the APK on your Android device to install.

---

## 🔑 Default Sign-in Credentials

| Role | Username / ID | Password / PIN | Description |
| :--- | :--- | :--- | :--- |
| **Developer (Master)** | `isecure` | `9326` *(or `isecure2026`)* | Developer Dashboard, Licensing, Feature Entitlements |
| **Center Administrator** | `admin` | `admin123` | Full Center Operations, Billing, Settings, User Management |
| **Staff Operator** | `operator` | `1234` | Inward Lots, BIS Voucher OCR, Label Printing |

---

## 🛠️ Build from Source

```bash
# Clone the repository
git clone https://github.com/Sneckwiper98/HuidTunchPro.git
cd HuidTunchPro

# Get Flutter packages
flutter pub get

# Run all unit and integration tests
flutter test

# Build Windows Release
flutter build windows --release

# Build Android Release APK
flutter build apk --release
```

---

## 📞 Developer Contact & Reselling Inquiries

**iSecure Systems**  
*Websites • Web Apps • Software • Mobile Apps*  
- 📱 Phone: `+91 9326770568`  
- 📧 Email: `isecuredeveloper@gmail.com`  
- 🌐 GitHub: [Sneckwiper98/HuidTunchPro](https://github.com/Sneckwiper98/HuidTunchPro)

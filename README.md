# PingApp Diagnostics

A premium, feature-rich network diagnostic utility application built with Flutter. It includes tools for Host Pinging (ICMP/TCP), LAN Subnet Scanning (with MAC/Vendor matching), DNS Lookup, IP Geolocation, and full Test Session History visualization.

---

## 🌟 Key Features

1. **Network Ping Utility (ICMP & TCP)**
   - Custom-engineered multi-platform ping parser.
   - **TCP Ping**: Support for pinging specific TCP ports (e.g., `80`, `443`, `22`), highly useful for bypass firewalls and servers blocking ICMP.
   - Real-time custom-painted latency waveform (no external heavy chart package dependencies, ensuring 100% build compatibility).
   - High-fidelity visual metrics showing Min, Max, Average response times, and Packet Loss.
   - Dark, terminal-style console logging with status color-coding.

2. **LAN Subnet Scanner**
   - High-concurrency network polling (probes `/24` subnet ranges in parallel chunks).
   - **ARP Cache Matching**: Integrates with local device ARP lookup tables (`arp -a` parsing) to discover exact hardware MAC addresses and device manufacturers.
   - Multi-vendor categorization (e.g., Apple, Xiaomi, Cisco, Huawei).

3. **DNS Query Tool**
   - Integrates with high-performance DNS-over-HTTPS (DoH) API from Cloudflare.
   - Resolves multiple records: `A` (IPv4), `AAAA` (IPv6), `CNAME`, `MX`, `TXT`, `NS`.
   - Returns TTL, Name details, and copy-to-clipboard functionality.

4. **IP Geolocation**
   - Dynamic auto-detect of the device's public IP address.
   - Map coordinate visuals (Latitude & Longitude) and geolocation fields (Country, Region, City, ZIP, Timezone, ISP).

5. **Diagnostic History**
   - Persisted diagnostic sessions utilizing local device storage (`shared_preferences`).
   - Swipe-to-delete and comprehensive detail modals allowing you to re-review logs and graphs from past runs.

---

## 📁 Codebase Directory Structure

```text
F:\space\pingApp\
├── lib/
│   ├── main.dart                      # App entry point, light/dark themes
│   ├── models/
│   │   ├── ping_session.dart          # Structure for individual packets & runs
│   │   └── ip_info.dart               # Structure for client/target geolocation
│   ├── services/
│   │   ├── ping_service.dart          # Native process ping execution & TCP socket ping
│   │   ├── lan_scanner_service.dart   # Concurrency socket polling & ARP reader
│   │   ├── dns_service.dart           # Cloudflare DoH & fallback lookup resolver
│   │   ├── ip_info_service.dart       # IP geolocation network client
│   │   └── history_service.dart       # Local history storage manager
│   ├── widgets/
│   │   ├── custom_card.dart           # Glassmorphic visual container
│   │   ├── ping_chart.dart            # CustomPainter real-time line chart
│   │   └── stats_grid.dart            # Min/Max/Avg/Loss grid cells
│   └── screens/
│       ├── dashboard_screen.dart      # Navigation frame
│       ├── ping_screen.dart           # Interactive ping screen
│       ├── lan_scanner_screen.dart    # Subnet scanner screen
│       ├── dns_lookup_screen.dart     # DNS lookup utility
│       ├── ip_info_screen.dart        # Geolocation UI
│       └── history_screen.dart        # Saved runs list & modals
├── pubspec.yaml                       # Package dependencies
└── README.md                          # Documentation
```

---

## 🚀 How to Run the Project

Since the Flutter SDK is installed on your environment but is not currently in this console's environment variables, follow these steps in your command shell where Flutter is configured:

### 1. Initialize Native Folders
Since this workspace contains the complete Dart and configuration codebase, you can auto-generate the native system wrappers (`android/`, `ios/`, `web/`, `windows/`, `macos/`, `linux/`) by running:
```bash
flutter create .
```
This inspects the existing files and builds the necessary target wrappers instantly.

### 2. Fetch Packages
Install the required packages from pub.dev:
```bash
flutter pub get
```

### 3. Run the App
To start the app on an attached device or emulator, execute:
```bash
flutter run
```
You can choose your target platform (Android, iOS, Web, Windows desktop, etc.).

# 🐻 Kuma v3 — Senior Swift Engineer Audit

> *"Apakah codebase ini production-grade? Apa yang bisa crash, leak, atau bikin Apple reject?"*

---

## Scorecard

| Area | Score | Verdict |
|---|---|---|
| Architecture Pattern | ⭐⭐⭐⭐ | Clean layers, good separation |
| Code Quality | ⭐⭐⭐ | Solid core, god-files present |
| Memory Safety | ⭐⭐⭐⭐ | Good buffer caps, [weak self] |
| Thread Safety | ⭐⭐⭐⭐ | @MainActor + NSLock correctly used |
| App Store Compliance | ⭐ | Critical blockers |
| Security | ⭐⭐ | Plaintext secrets, injection surface |
| Testing | ⭐ | Zero coverage |
| Accessibility | ⭐ | Zero implementation |
| Error Handling | ⭐⭐⭐ | Mostly good, some fatalError |
| Build Hygiene | ⭐⭐⭐ | Multiple build_err logs suggest instability |

---

## 🔴 CRITICAL — Will Crash or Get Rejected

### C1. `fatalError()` in DatabaseManager — Production Crash

```swift
// DatabaseManager.swift:33
} catch {
    fatalError("Failed to initialize SQLite database: \(error)")
}
```

**Impact**: App crashes instantly if:
- Disk is full
- App Support directory permissions are wrong
- SQLite file is corrupted after a bad update
- User runs app from read-only volume

**Fix**: Return `Result<DatabaseQueue, Error>` or use optional with error dialog:

```swift
init() throws {
    // ... same setup ...
    self.dbQueue = try DatabaseQueue(path: dbURL.path, configuration: config)
    try setupMigrations()
}
```

Then in `AppStore.init()`, catch and present `NSAlert` with "Database could not be opened" before gracefully exiting.

---

### C2. App Sandbox — Distribution Strategy Blocker

**No `.entitlements` file exists.** The app:

| What Kuma Does | Sandbox Compatibility |
|---|---|
| Spawns `/usr/bin/ssh`, `/usr/sbin/lsof`, `/bin/kill` | ❌ Blocked |
| Runs `kubectl`, `docker`, `podman` from user PATH | ❌ Blocked |
| Creates process groups with `setsid` / `kill(-pid)` | ❌ Blocked |
| Reads `~/.kube/config` | ❌ Needs entitlement |
| Writes to `~/Library/Application Support/Kuma/` | ✅ Allowed (app container) |
| `NSOpenPanel` for file picking | ✅ Allowed (powerbox) |

**Verdict**: Mac App Store distribution is **architecturally incompatible** with Kuma's core functionality. You'd need:
- XPC helper tool with elevated privileges (separate target, separate review)
- System Extension or Network Extension for SSH
- Complete rewrite of ProcessRunner to work through XPC

**Recommendation**: Direct distribution with **Developer ID signing + notarization**. Still need an entitlements file:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>com.apple.security.app-sandbox</key>
    <false/>
    <key>com.apple.security.network.client</key>
    <true/>
</dict>
</plist>
```

---

### C3. Privacy Manifest Missing

Required since Spring 2024 for all apps submitted to Apple (even notarized). Kuma uses:

| API | Required Reason Category |
|---|---|
| `UserDefaults` | `NSPrivacyAccessedAPICategoryUserDefaults` |
| `FileManager` timestamps | `NSPrivacyAccessedAPICategoryFileTimestamp` |
| System boot time (via ProcessInfo) | `NSPrivacyAccessedAPICategorySystemBootTime` |

Need a `PrivacyInfo.xcprivacy` file in the Xcode target.

---

### C4. 21 Sequential Migrations — No Rollback Safety

```
v1 → v2 → v3 → ... → v21
```

One failing migration = **app dead**. And there's no:
- Migration test suite
- Backup before migration
- Rollback mechanism
- Version compatibility check in `DataPortService.importAll`

The `importAll` function doesn't even check `backup.version`:

```swift
let backup = try decoder.decode(KumaBackup.self, from: data)
// No version check — future versions with new fields will silently fail
```

---

## 🟡 ARCHITECTURE VIOLATIONS

### A1. ServicesDeckViewModel Violates Layer Boundary

```swift
// ServicesDeckViewModel.swift:6
import GRDB  // ❌ Presentation layer importing Data layer dependency

// ServicesDeckViewModel.swift:14-15
private let serviceRepo = ServiceRepository()  // ❌ Direct repo access
private let providerRepo = ProviderRepository()
```

Per AGENTS.md rules:
> *"Presentation Layer must never import GRDB or access repositories directly. Always go through Stores."*

This ViewModel should read from `ServiceStore` and call Store methods, not instantiate its own repositories.

**Impact**: Dual source of truth — `ServiceStore` and `ServicesDeckViewModel` both hold `services` arrays that can drift out of sync.

---

### A2. God-File Violations

AGENTS.md rule: *"A single View file should ideally be under 150 lines. If a View exceeds ~200 lines, it MUST be decomposed."*

| File | Lines | Violation |
|---|---|---|
| `FormKit.swift` | 1,125 | 7.5x limit — all form components in 1 file |
| `ServicesDeckViewModel.swift` | 895 | Should be split by concern |
| `ServiceStore.swift` | 895 | Process orchestration mixed with CRUD |
| `ServiceInspectorView.swift` | 804 | ~78 @State vars, 5.4x limit |
| `ProcessRunner.swift` | 641 | Buffer classes + runner should be separate files |
| `CreateServiceView.swift` | 462 | 3x limit |

**Recommended decomposition for ServiceStore.swift**:

```
ServiceStore.swift (CRUD, state, public API) — ~200 lines
ServiceProcessOrchestrator.swift (start/stop/restart logic) — ~300 lines
ServiceContainerPoller.swift (container status polling) — ~100 lines
```

**Recommended decomposition for FormKit.swift**:

```
FormKit/
├── KumaFormSection.swift
├── KumaTextField.swift
├── KumaTextAreaField.swift
├── KumaSecureField.swift
├── KumaPickerField.swift
├── KumaToggleField.swift
├── KumaFilePickerField.swift
├── KumaPortMappingEditor.swift
├── KumaKeyValueEditor.swift
└── KumaListManager.swift
```

---

### A3. Duplicate `discoverChildPids` Implementation

Same function exists in two places:
- `ProcessRunner.swift` L620-640
- `ProcessRegistry.swift` L85-105

Extract to shared utility.

---

### A4. ContentView Creates Its Own SidebarStore

```swift
// ContentView.swift:4
@State private var store = SidebarStore.makeDefault()
```

But `AppStore` also has `sidebarStore`:
```swift
// AppStore.swift:12
let sidebarStore: SidebarStore
```

Two SidebarStore instances = state divergence. ContentView should use `@Environment(AppStore.self)` and access `appStore.sidebarStore`.

---

## 🔐 SECURITY

### S1. Plaintext Secrets in SQLite

| Secret | Storage | Should Be |
|---|---|---|
| `provider.sshPassword` | SQLite plaintext | macOS Keychain |
| `provider.ngrokAuthToken` | SQLite plaintext | macOS Keychain |
| `kubeConfig.configContent` | SQLite plaintext | Keychain or encrypted blob |

SQLite database file at `~/Library/Application Support/Kuma/db.sqlite` is readable by any app (no sandbox). Any malicious process can steal SSH credentials.

**Fix**: Use `Security.framework`:
```swift
import Security

enum KeychainHelper {
    static func save(key: String, value: String) throws { ... }
    static func read(key: String) -> String? { ... }
    static func delete(key: String) throws { ... }
}
```

Store only a Keychain reference key in the Provider record, not the actual secret.

---

### S2. SSH Askpass Temp Script

```swift
// ServiceStore.swift:577-584
let scriptURL = tempDir.appendingPathComponent("askpass-\(UUID().uuidString).sh")
let scriptContent = """
#!/bin/sh
echo '\(escapedPassword)'
"""
try scriptContent.write(to: scriptURL, atomically: true, encoding: .utf8)
```

The script contains the raw password on disk (even temporarily). The cleanup happens in `onExit` — if the process crashes before exit, the file persists. Add a `defer` cleanup and consider using environment variables instead.

---

## ⚡ PERFORMANCE

### P1. ProcessMonitorChecker Uses `waitUntilExit()` Blocking

```swift
// ProcessMonitorChecker.swift:57
process.run()
process.waitUntilExit()  // ❌ Blocks calling thread
```

This runs on `@MainActor` context (the class is `@MainActor`). While wrapped in a `Task`, calling `waitUntilExit()` blocks the cooperative thread pool thread. Should use `terminationHandler` pattern like `ProcessRunner` does.

---

### P2. Container Poller Uses `Task.sleep(nanoseconds:)` (Deprecated Pattern)

```swift
// ServiceStore.swift:814
try await Task.sleep(nanoseconds: 6_000_000_000)
```

Use the modern API:
```swift
try await Task.sleep(for: .seconds(6))
```

Same in `HealthCheckMonitor` and `ProcessMonitorChecker`.

---

### P3. Startup Template Schema = Dead Weight

Migration `v9` creates `startup_template` and `startup_template_item` tables, but:
- No `StartupTemplate` model in Domain
- No `StartupTemplateRepository`
- No `StartupTemplateStore`
- No UI anywhere

Two empty tables consuming schema space and migration complexity for nothing.

---

## 🧪 TESTING

### T1. Zero Test Coverage

| Layer | Test Files | Coverage |
|---|---|---|
| Domain Models | 0 | 0% |
| Repositories | 0 | 0% |
| Stores | 0 | 0% |
| ViewModels | 0 | 0% |
| Core Services | 0 | 0% |
| Migrations | 0 | 0% |
| UI | 0 | 0% |

**Minimum viable test suite** for a commercial app:

```
Tests/
├── Domain/
│   └── ProviderTypeTests.swift
├── Data/
│   ├── MigrationTests.swift          ← CRITICAL (21 migrations)
│   ├── ServiceRepositoryTests.swift
│   └── ProviderRepositoryTests.swift
├── Stores/
│   ├── ServiceStoreTests.swift
│   └── WorkspaceStoreTests.swift
├── Core/
│   ├── ProcessRunnerTests.swift
│   ├── CircularLogBufferTests.swift
│   └── DependencyCheckerTests.swift
└── Integration/
    └── DataPortServiceTests.swift
```

`DatabaseManager(inMemory: true)` already exists — this was clearly built for testing but never used!

---

## ♿ ACCESSIBILITY

### Acc1. Zero Accessibility Implementation

```bash
$ grep -r "accessibilityLabel\|accessibilityHint\|accessibilityIdentifier" Kuma/
# (no results)
```

VoiceOver users literally cannot use this app. Every interactive element needs at minimum:
- `accessibilityLabel` — what is this?
- `accessibilityHint` — what happens when I activate it?

Critical spots: service cards, start/stop buttons, sidebar items, form fields.

### Acc2. No `AccessibilityReduceMotion` Check

AGENTS.md says:
> *"Respect `AccessibilityReduceMotion`"*

But there's zero usage. All hover animations, status pulse dots, and transitions should check:
```swift
@Environment(\.accessibilityReduceMotion) var reduceMotion
```

---

## 🧹 MISCELLANEOUS

### M1. "Launch at Login" Toggle = Broken

`SettingsStore` has `launchAtLoginKey` but no `SMAppService` import anywhere. The settings UI has a toggle that saves a UserDefault, but the app never actually registers with the system.

**Fix**:
```swift
import ServiceManagement

func setLaunchAtLogin(_ enabled: Bool) {
    if enabled {
        try? SMAppService.mainApp.register()
    } else {
        try? SMAppService.mainApp.unregister()
    }
}
```

### M2. Build Artifacts in Repository

```
build_err.log (45KB)
build_err2.log (13KB)
build_err3.log (49KB)
build_err4.log (32KB)
build_output.log (50KB)
build_output_clean.log (226KB)
build_output_err.log (30KB)
build_output_fixed.log (39KB)
build_output_full.log (26KB)
```

9 build log files committed to source control. Add to `.gitignore`.

### M3. Bundle Identifier = Personal

```
PRODUCT_BUNDLE_IDENTIFIER = nsrvel.Kuma
```

For commercial distribution, consider a more professional bundle ID:
```
com.kuma.app
app.kuma.desktop
```

### M4. Version/Build Number Still at Initial

```
MARKETING_VERSION = 1.0
CURRENT_PROJECT_VERSION = 1
```

Should implement proper semantic versioning (1.0.0) and auto-incrementing build numbers.

---

## Priority Action Plan

### Sprint 1 — Ship Blockers (1 week)

- [ ] Replace `fatalError()` in `DatabaseManager` with graceful error
- [ ] Create `PrivacyInfo.xcprivacy`
- [ ] Create entitlements file for direct distribution
- [ ] Implement `SMAppService` for Launch at Login
- [ ] Fix `ContentView` dual SidebarStore
- [ ] Fix `ServicesDeckViewModel` layer violation (remove GRDB import)
- [ ] Move SSH password + ngrok token to Keychain
- [ ] Clean up build logs from repo

### Sprint 2 — Quality Foundation (1-2 weeks)

- [ ] Write migration test suite (use `DatabaseManager(inMemory: true)`)
- [ ] Write `CircularLogBuffer` unit tests
- [ ] Write `ServiceStore` core tests (CRUD + state transitions)
- [ ] Write `DataPortService` round-trip test
- [ ] Decompose `FormKit.swift` → individual component files
- [ ] Decompose `ServiceStore.swift` → extract process orchestration
- [ ] Deduplicate `discoverChildPids`
- [ ] Fix `Task.sleep(nanoseconds:)` → `Task.sleep(for:)`
- [ ] Fix `ProcessMonitorChecker` blocking `waitUntilExit()`

### Sprint 3 — Polish (1-2 weeks)

- [ ] Add accessibility labels to all interactive elements
- [ ] Add `AccessibilityReduceMotion` checks
- [ ] Add `Sparkle` for auto-updates
- [ ] Setup `MenuBarExtra` with service status
- [ ] Add keyboard shortcuts (`CommandGroup` / `CommandMenu`)
- [ ] Proper semantic versioning + CI build numbering
- [ ] Professional bundle identifier

---

## Verdict

Architecture foundation-nya bagus (layered, Observable, GRDB). Tapi ada `fatalError` yang bisa crash production, plaintext secrets, god-files yang violate own rules, zero tests, dan sandbox incompatibility. Butuh **~3-4 sprint** buat production-grade quality.

Bukan rewrite — tapi hardening. Core-nya solid, yang kurang adalah defensive programming, compliance, dan engineering discipline (tests, accessibility, decomposition).

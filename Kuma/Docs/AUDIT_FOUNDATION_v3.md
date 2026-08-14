# Kuma v3 — Technical Audit & Architectural Revamp Roadmap

> **Tanggal Audit**: 5 Agustus 2026  
> **Target Scope**: Architectural Foundation, Data Layer, State Management, Process Execution, Lifecycle, & Default Seed Strategy  
> **Lokasi File**: `Kuma/Docs/AUDIT_FOUNDATION_v3.md`

---

## 1. Executive Summary

Berdasarkan analisis dan audit komprehensif pada pondasi aplikasi **Kuma v3**, telah teridentifikasi beberapa isu arsitektural mendasar yang mempengaruhi stabilitas, performa, ketahanan *state management*, serta *user experience* pada instalasi pertama (*first-time onboarding*).

Dokumen ini menyajikan audit menyeluruh beserta rencana aksi refactoring (*Revamp Roadmap*) untuk memperkuat pondasi aplikasi Kuma agar *maintainable*, modular, *thread-safe*, dan siap berkembang dalam jangka panjang.

---

## 2. Temuan Audit (Audit Findings)

### 🔴 1. Masalah Inisialisasi Workspace & Seed Data Demo
* **Deskripsi**: `SeedService.swift` saat ini hanya menyuntikkan 1 service demo (*Is Google Healthy?*) dengan provider `httpCheck` ke `https://google.com`.
* **Isu Utama**:
  1. Jika pengguna belum pernah membuat service, aplikasi terasa sepi dan demo `httpCheck` saja kurang mendemonstrasikan kapabilitas utama Kuma (seperti `kubePortForward`, `docker`, atau `shell`).
  2. Format nama workspace default menggunakan `Workspace.defaultName` (`"User's Space"`), namun pencocokan active workspace ID di `SidebarStore.swift` masih menggunakan rujukan *hardcoded* UUID `.stable("workspace.default-space")` yang rentan desinkronisasi dari data asli di database SQLite GRDB.

### 🔴 2. Sinkronisasi State & Duplikasi Logic antara `AppStore` vs `SidebarStore` vs `WorkspaceStore`
* **Deskripsi**:
  1. `AppStore` mencoba memuat `workspaceStore.loadWorkspaces()` dan `sidebarStore.loadWorkspaces()` secara berdampingan saat *bootstrap*, namun `SidebarStore` memiliki instance terpisah dari `WorkspaceStoring` dan menyimpan *cached workspaces* sendiri.
  2. Pemilihan workspace aktif (`activeWorkspaceID`) dilakukan di multiple tempat (di `AppStore.swift`, `SidebarStore.swift`, dan `ContentView.swift`), membuat aliran *single source of truth* terpecah.

### 🔴 3. `ServiceStore` Over-Responsibility (God Object Pattern)
* **Deskripsi**: File `ServiceStore.swift` mencapai **~1,200 baris kode**.
* **Tanggung Jawab yang Tercampur**:
  - CRUD database & batch operation
  - Subprocess execution & runner management (`kubectl`, `docker`, `shell`, `ssh`, `tunnel`)
  - Status Polling (`ServiceContainerPoller.swift`)
  - Log buffering (`CircularLogBuffer`)
  - Notification handling (`sendCrashNotification`)
* **Dampak**: Sulit di-unit test, risiko *data race* atau *deadlock* jika tidak dikelola dengan satu pintu siklus hidup (*lifecycle execution engine*).

### 🔴 4. Lifecycle Process & FD (File Descriptor) Leaks Potential
* **Deskripsi**:
  1. Saat subprocess (`ProcessRunner`) dijalankan untuk shell/SSH, pembersihan Pipe dan FileHandle bergantung pada closure callback. Jika terjadi termination tak terduga, ada potensi *fd leak*.
  2. Penanganan `stopAllForTermination()` menggunakan *fire-and-forget* `docker compose down` tanpa timeout guard yang terukur.

---

## 3. Rencana Revamp & Refactoring (Actionable Roadmap)

### Phase 1: Enhancement Seed Service & Rich Demo Experience
* Update [SeedService.swift](file:///Users/putra/Development/Personal/Explore/Kuma/Kuma/Data/Seed/SeedService.swift) untuk menyuntikkan **Multi-Provider Demo Services** pada instalasi pertama:
  1. **Google Health Check** (`httpCheck` -> `https://google.com`)
  2. **Local Echo / HTTP Mock** (`shell` -> `python3 -m http.server 8080` atau simple shell listener)
  3. **Sample K8s Port-Forward / Docker Compose (Disabled by Default / Template)** agar pengguna dapat melihat berbagai variasi provider yang didukung Kuma.

### Phase 2: Single Source of Truth Workspace Management
* Merapikan [SidebarStore.swift](file:///Users/putra/Development/Personal/Explore/Kuma/Kuma/Features/AppShell/Process/SidebarStore.swift) dan [AppStore.swift](file:///Users/putra/Development/Personal/Explore/Kuma/Kuma/Stores/AppStore.swift):
  - Jadikan `WorkspaceStore` sebagai *single authority* data workspace.
  - `SidebarStore` hanya membaca list workspace dari `WorkspaceStore` dan mengelola UI navigation state (selection, expansion).
  - Hilangkan rujukan hardcoded ID yang berpotensi *mismatch*.

### Phase 3: ServiceStore Decoupling & Modular Execution Engines
* Memecah `ServiceStore.swift` menjadi beberapa komponen terisolasi:
  - **`ServiceStore`**: Berfokus murni pada reactive state, UI binding, dan komunikasi dengan Repository layer.
  - **`ServiceExecutionEngine`**: Mengisolasi logika pengoperasian runner (Kube, Docker, Shell, SSH, Tunnel, Monitor).
  - **`ServiceLogManager`**: Mengelola siklus hidup `CircularLogBuffer` untuk tiap session running service.

---

## 4. Matriks Verifikasi & Pengujian (Verification Plan)

| Area Pengujian | Metode Verifikasi | Ekspektasi Outcome |
| --- | --- | --- |
| **First Launch Seed** | Reset DB via settings / clean install | Membentuk workspace `"User's Space"` dengan demo services yang valid & kaya |
| **Workspace Navigation** | Ganti active workspace di sidebar | Active Workspace ID tersinkronisasi 100% tanpa error null/missing service |
| **Process Termination** | Quit app saat service running | Semua child process (shell, kubectl, docker) mati bersih tanpa orphan PID |
| **Unit Test Coverage** | `swift test` / XCTest suite | `MigrationTests`, `ServiceStoreTests`, & `WorkspaceTests` pass 100% |

---

> *Dokumen audit ini menjadi acuan utama untuk pelaksanaan revamp pondasi Kuma v3.*

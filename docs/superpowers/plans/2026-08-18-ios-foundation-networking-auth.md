# iOS Foundation, Networking & Auth Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Stand up a buildable, testable iOS 17+ SwiftUI app that authenticates real users against the existing Supabase backend (sign up, sign in, sign out, create household) and routes them to Login, Onboarding, or a Main placeholder based on session state.

**Architecture:** Single Xcode project (generated via XcodeGen from `ios/project.yml`, `.xcodeproj` itself git-ignored). Swift Concurrency (async/await) throughout; `@Observable` view models; thin protocol-backed services (`AuthServicing`, `HouseholdRepositoring`) so business logic is unit-testable with mocks, while the live implementations wrap the official `supabase-swift` SDK.

**Tech Stack:** Swift 6, SwiftUI, XCTest, XcodeGen, `supabase-community/supabase-swift` (Auth + PostgREST), iOS 17.0 deployment target.

**Spec:** `docs/superpowers/specs/2026-08-18-ios-foundation-networking-auth-design.md`

## Global Constraints

- iOS 17.0 minimum deployment target — use `@Observable` (Observation framework), not `ObservableObject`/Combine.
- Swift Concurrency (`async`/`await`) for all asynchronous code; no Combine in app code.
- Networking/auth goes through the official `supabase-swift` package — never hand-rolled `URLSession` calls to GoTrue/PostgREST.
- `Config/Secrets.xcconfig` holds `SUPABASE_URL` / `SUPABASE_ANON_KEY` and is git-ignored; `Config/Secrets.xcconfig.example` is committed as the template. No key is ever hardcoded in Swift source.
- All user-facing strings are Portuguese (pt-BR), matching the web app's tone.
- Project files live under `ios/` at the repo root, alongside the existing Next.js app — no existing web files are touched.
- Every service that talks to the network sits behind a protocol (`AuthServicing`, `HouseholdRepositoring`) with a mock implementation in the test target, so view models are unit-testable without a network connection.

---

## File Structure

```
ios/
├── project.yml                                  XcodeGen spec (targets, deployment target, SPM deps, schemes)
├── Config/
│   ├── Secrets.xcconfig.example                 committed template
│   └── Secrets.xcconfig                          git-ignored, real values
├── PainelFinanceiro/
│   ├── Info.plist
│   ├── App/
│   │   ├── PainelFinanceiroApp.swift             @main entry point, wires live services
│   │   └── RootView.swift                         switches Login / Onboarding / Main by session state
│   ├── Core/
│   │   ├── Networking/
│   │   │   └── SupabaseClient.swift               SupabaseConfig + SupabaseClient.shared
│   │   └── Auth/
│   │       ├── AuthUser.swift
│   │       ├── AuthServicing.swift                protocol
│   │       ├── LiveAuthService.swift               supabase-swift-backed implementation
│   │       ├── AuthErrorMapper.swift               Error → pt-BR message
│   │       └── AuthState.swift                     @Observable session state
│   ├── Features/
│   │   ├── Auth/
│   │   │   ├── LoginViewModel.swift
│   │   │   ├── LoginView.swift
│   │   │   ├── SignUpViewModel.swift
│   │   │   └── SignUpView.swift
│   │   └── Onboarding/
│   │       ├── CreateHouseholdViewModel.swift
│   │       └── CreateHouseholdView.swift
│   └── Models/
│       ├── Household.swift
│       ├── HouseholdMember.swift
│       └── HouseholdRepositoring.swift            protocol + LiveHouseholdRepository
└── PainelFinanceiroTests/
    ├── Support/
    │   ├── AuthServiceMock.swift
    │   ├── HouseholdRepositoryMock.swift
    │   └── StubError.swift
    ├── SupabaseConfigTests.swift
    ├── AuthErrorMapperTests.swift
    ├── AuthServiceMockTests.swift
    ├── AuthStateTests.swift
    ├── LoginViewModelTests.swift
    ├── SignUpViewModelTests.swift
    ├── CreateHouseholdViewModelTests.swift
    └── SessionRouterTests.swift
```

---

### Task 1: Project scaffolding (XcodeGen)

**Files:**
- Create: `ios/project.yml`
- Create: `ios/Config/Secrets.xcconfig.example`
- Create: `ios/Config/Secrets.xcconfig` (git-ignored)
- Create: `ios/PainelFinanceiro/Info.plist`
- Create: `ios/PainelFinanceiro/App/PainelFinanceiroApp.swift` (temporary minimal version, replaced in Task 10)
- Create: `ios/PainelFinanceiroTests/SmokeTests.swift`
- Modify: `.gitignore` (repo root)

**Interfaces:**
- Produces: an Xcode scheme named `PainelFinanceiro` that builds the app target and runs the `PainelFinanceiroTests` target.

- [ ] **Step 1: Create the XcodeGen project spec**

`ios/project.yml`:

```yaml
name: PainelFinanceiro
options:
  bundleIdPrefix: com.painelfinanceiro
  deploymentTarget:
    iOS: "17.0"
configFiles:
  Debug: Config/Secrets.xcconfig
  Release: Config/Secrets.xcconfig
packages:
  Supabase:
    url: https://github.com/supabase/supabase-swift
    from: 2.0.0
targets:
  PainelFinanceiro:
    type: application
    platform: iOS
    sources:
      - PainelFinanceiro
    info:
      path: PainelFinanceiro/Info.plist
      properties:
        UILaunchScreen: {}
        UISupportedInterfaceOrientations:
          - UIInterfaceOrientationPortrait
        SUPABASE_URL: $(SUPABASE_URL)
        SUPABASE_ANON_KEY: $(SUPABASE_ANON_KEY)
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.painelfinanceiro.app
        SWIFT_VERSION: "6.0"
    dependencies:
      - package: Supabase
        product: Supabase
  PainelFinanceiroTests:
    type: bundle.unit-test
    platform: iOS
    sources:
      - PainelFinanceiroTests
    settings:
      base:
        SWIFT_VERSION: "6.0"
    dependencies:
      - target: PainelFinanceiro
schemes:
  PainelFinanceiro:
    build:
      targets:
        PainelFinanceiro: all
        PainelFinanceiroTests: [test]
    test:
      targets:
        - PainelFinanceiroTests
```

- [ ] **Step 2: Create the Secrets xcconfig template and local file**

`ios/Config/Secrets.xcconfig.example`:

```
// Copie para Secrets.xcconfig e preencha com os dados do seu projeto Supabase
// (Project Settings > API no painel do Supabase). Secrets.xcconfig é git-ignored.
//
// xcconfig trata "//" como início de comentário, então a URL precisa do
// truque "$()" para escapar a barra dupla de "https://".
SUPABASE_URL = https:/$()/SEU-PROJETO.supabase.co
SUPABASE_ANON_KEY = sua-anon-key
```

`ios/Config/Secrets.xcconfig` (same content, real placeholder values so the project builds before a real Supabase project is wired up):

```
SUPABASE_URL = https:/$()/example.supabase.co
SUPABASE_ANON_KEY = placeholder-anon-key
```

- [ ] **Step 3: Add the iOS entries to `.gitignore`**

Append to the repo-root `.gitignore`:

```
# iOS
ios/*.xcodeproj/
ios/Config/Secrets.xcconfig
ios/.build/
```

- [ ] **Step 4: Create Info.plist**

`ios/PainelFinanceiro/Info.plist`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key>
  <string>pt_BR</string>
  <key>CFBundleShortVersionString</key>
  <string>1.0</string>
  <key>CFBundleVersion</key>
  <string>1</string>
</dict>
</plist>
```

- [ ] **Step 5: Create a minimal placeholder app entry point**

`ios/PainelFinanceiro/App/PainelFinanceiroApp.swift` (replaced with the real wiring in Task 10 — this only exists so the project builds):

```swift
import SwiftUI

@main
struct PainelFinanceiroApp: App {
    var body: some Scene {
        WindowGroup {
            Text("Painel Financeiro")
        }
    }
}
```

- [ ] **Step 6: Create a smoke test**

`ios/PainelFinanceiroTests/SmokeTests.swift`:

```swift
import XCTest

final class SmokeTests: XCTestCase {
    func test_projectBuildsAndRunsTests() {
        XCTAssertEqual(2 + 2, 4)
    }
}
```

- [ ] **Step 7: Generate the Xcode project and verify it builds and tests pass**

Run:
```bash
cd ios && xcodegen generate
xcodebuild build -project PainelFinanceiro.xcodeproj -scheme PainelFinanceiro \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' | tail -20
xcodebuild test -project PainelFinanceiro.xcodeproj -scheme PainelFinanceiro \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' | tail -30
```
Expected: `BUILD SUCCEEDED` and `Test Suite ... passed`, `SmokeTests.test_projectBuildsAndRunsTests` passes.

- [ ] **Step 8: Commit**

```bash
git add ios/project.yml ios/Config/Secrets.xcconfig.example ios/PainelFinanceiro/Info.plist \
  ios/PainelFinanceiro/App/PainelFinanceiroApp.swift ios/PainelFinanceiroTests/SmokeTests.swift .gitignore
git commit -m "feat(ios): scaffold Xcode project via XcodeGen"
```

---

### Task 2: Supabase configuration and client singleton

**Files:**
- Create: `ios/PainelFinanceiro/Core/Networking/SupabaseClient.swift`
- Test: `ios/PainelFinanceiroTests/SupabaseConfigTests.swift`

**Interfaces:**
- Produces: `SupabaseConfig.url(from:)`, `SupabaseConfig.anonKey(from:)` (pure functions, `throws SupabaseConfig.MissingConfigError`), `SupabaseConfig.url` / `SupabaseConfig.anonKey` (computed from `Bundle.main`, used by the app), `SupabaseClient.shared` (the configured `Supabase.SupabaseClient`).

- [ ] **Step 1: Write the failing test**

`ios/PainelFinanceiroTests/SupabaseConfigTests.swift`:

```swift
import XCTest
@testable import PainelFinanceiro

final class SupabaseConfigTests: XCTestCase {
    func test_url_parsesValidURLFromInfoDictionary() throws {
        let url = try SupabaseConfig.url(from: ["SUPABASE_URL": "https://xyz.supabase.co"])
        XCTAssertEqual(url.absoluteString, "https://xyz.supabase.co")
    }

    func test_url_throwsWhenMissing() {
        XCTAssertThrowsError(try SupabaseConfig.url(from: [:]))
    }

    func test_anonKey_returnsValueFromInfoDictionary() throws {
        let key = try SupabaseConfig.anonKey(from: ["SUPABASE_ANON_KEY": "abc123"])
        XCTAssertEqual(key, "abc123")
    }

    func test_anonKey_throwsWhenEmpty() {
        XCTAssertThrowsError(try SupabaseConfig.anonKey(from: ["SUPABASE_ANON_KEY": ""]))
    }
}
```

- [ ] **Step 2: Run and verify it fails**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/SupabaseConfigTests | tail -30`
Expected: FAIL — `SupabaseConfig` does not exist.

- [ ] **Step 3: Implement `SupabaseConfig` and `SupabaseClient.shared`**

`ios/PainelFinanceiro/Core/Networking/SupabaseClient.swift`:

```swift
import Foundation
import Supabase

enum SupabaseConfig {
    struct MissingConfigError: Error {
        let key: String
    }

    static func url(from infoDictionary: [String: Any]?) throws -> URL {
        guard let string = infoDictionary?["SUPABASE_URL"] as? String,
              let url = URL(string: string) else {
            throw MissingConfigError(key: "SUPABASE_URL")
        }
        return url
    }

    static func anonKey(from infoDictionary: [String: Any]?) throws -> String {
        guard let key = infoDictionary?["SUPABASE_ANON_KEY"] as? String, !key.isEmpty else {
            throw MissingConfigError(key: "SUPABASE_ANON_KEY")
        }
        return key
    }

    static var url: URL {
        guard let url = try? url(from: Bundle.main.infoDictionary) else {
            fatalError("SUPABASE_URL ausente/inválida — configure ios/Config/Secrets.xcconfig")
        }
        return url
    }

    static var anonKey: String {
        guard let key = try? anonKey(from: Bundle.main.infoDictionary) else {
            fatalError("SUPABASE_ANON_KEY ausente — configure ios/Config/Secrets.xcconfig")
        }
        return key
    }
}

extension SupabaseClient {
    static let shared = SupabaseClient(supabaseURL: SupabaseConfig.url, supabaseKey: SupabaseConfig.anonKey)
}
```

- [ ] **Step 4: Run and verify it passes**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/SupabaseConfigTests | tail -30`
Expected: PASS, all 4 tests green.

- [ ] **Step 5: Commit**

```bash
git add ios/PainelFinanceiro/Core/Networking/SupabaseClient.swift ios/PainelFinanceiroTests/SupabaseConfigTests.swift
git commit -m "feat(ios): add Supabase config and client singleton"
```

---

### Task 3: Auth error mapping

**Files:**
- Create: `ios/PainelFinanceiro/Core/Auth/AuthErrorMapper.swift`
- Create: `ios/PainelFinanceiroTests/Support/StubError.swift`
- Test: `ios/PainelFinanceiroTests/AuthErrorMapperTests.swift`

**Interfaces:**
- Produces: `AuthErrorMapper.message(for: Error) -> String`.

- [ ] **Step 1: Write the failing test**

`ios/PainelFinanceiroTests/Support/StubError.swift`:

```swift
struct StubError: LocalizedError {
    let errorDescription: String?
}
```

`ios/PainelFinanceiroTests/AuthErrorMapperTests.swift`:

```swift
import XCTest
@testable import PainelFinanceiro

final class AuthErrorMapperTests: XCTestCase {
    func test_invalidCredentials_mapsToPortugueseMessage() {
        let message = AuthErrorMapper.message(for: StubError(errorDescription: "Invalid login credentials"))
        XCTAssertEqual(message, "E-mail ou senha incorretos.")
    }

    func test_userAlreadyRegistered_mapsToPortugueseMessage() {
        let message = AuthErrorMapper.message(for: StubError(errorDescription: "User already registered"))
        XCTAssertEqual(message, "Este e-mail já está cadastrado.")
    }

    func test_networkError_mapsToPortugueseMessage() {
        let message = AuthErrorMapper.message(for: StubError(errorDescription: "The network connection was lost"))
        XCTAssertEqual(message, "Sem conexão com a internet. Tente novamente.")
    }

    func test_unknownError_fallsBackToOriginalDescription() {
        let message = AuthErrorMapper.message(for: StubError(errorDescription: "Something odd happened"))
        XCTAssertEqual(message, "Something odd happened")
    }
}
```

- [ ] **Step 2: Run and verify it fails**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/AuthErrorMapperTests | tail -30`
Expected: FAIL — `AuthErrorMapper` does not exist.

- [ ] **Step 3: Implement `AuthErrorMapper`**

`ios/PainelFinanceiro/Core/Auth/AuthErrorMapper.swift`:

```swift
import Foundation

enum AuthErrorMapper {
    static func message(for error: Error) -> String {
        let description = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription

        if description == "Invalid login credentials" {
            return "E-mail ou senha incorretos."
        }
        if description.contains("already registered") {
            return "Este e-mail já está cadastrado."
        }
        if description.lowercased().contains("network") {
            return "Sem conexão com a internet. Tente novamente."
        }
        return description
    }
}
```

- [ ] **Step 4: Run and verify it passes**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/AuthErrorMapperTests | tail -30`
Expected: PASS, all 4 tests green.

- [ ] **Step 5: Commit**

```bash
git add ios/PainelFinanceiro/Core/Auth/AuthErrorMapper.swift ios/PainelFinanceiroTests/Support/StubError.swift ios/PainelFinanceiroTests/AuthErrorMapperTests.swift
git commit -m "feat(ios): add auth error to pt-BR message mapper"
```

---

### Task 4: `AuthServicing` protocol, mock, and live implementation

**Files:**
- Create: `ios/PainelFinanceiro/Core/Auth/AuthUser.swift`
- Create: `ios/PainelFinanceiro/Core/Auth/AuthServicing.swift`
- Create: `ios/PainelFinanceiro/Core/Auth/LiveAuthService.swift`
- Create: `ios/PainelFinanceiroTests/Support/AuthServiceMock.swift`
- Test: `ios/PainelFinanceiroTests/AuthServiceMockTests.swift`

**Interfaces:**
- Consumes: `SupabaseClient.shared` (Task 2).
- Produces: `AuthUser { id: UUID, email: String? }` (Equatable), `protocol AuthServicing { var userChanges: AsyncStream<AuthUser?> { get }; func currentUser() async -> AuthUser?; func signIn(email: String, password: String) async throws; func signUp(email: String, password: String) async throws; func signOut() async throws }`, `LiveAuthService: AuthServicing`, `AuthServiceMock: AuthServicing` (test target, records calls, lets tests stub `signInError`/`signUpError`/`stubbedUser`).

- [ ] **Step 1: Write the failing test for the mock's own behavior**

`ios/PainelFinanceiroTests/Support/AuthServiceMock.swift`:

```swift
@testable import PainelFinanceiro

final class AuthServiceMock: AuthServicing {
    private(set) var signInCalls: [(email: String, password: String)] = []
    private(set) var signUpCalls: [(email: String, password: String)] = []
    private(set) var signOutCallCount = 0
    var signInError: Error?
    var signUpError: Error?
    var stubbedUser: AuthUser?

    private let stream: AsyncStream<AuthUser?>
    private let continuation: AsyncStream<AuthUser?>.Continuation

    init() {
        (stream, continuation) = AsyncStream<AuthUser?>.makeStream()
    }

    var userChanges: AsyncStream<AuthUser?> { stream }

    func currentUser() async -> AuthUser? { stubbedUser }

    func signIn(email: String, password: String) async throws {
        signInCalls.append((email, password))
        if let signInError { throw signInError }
        let user = AuthUser(id: UUID(), email: email)
        stubbedUser = user
        continuation.yield(user)
    }

    func signUp(email: String, password: String) async throws {
        signUpCalls.append((email, password))
        if let signUpError { throw signUpError }
        let user = AuthUser(id: UUID(), email: email)
        stubbedUser = user
        continuation.yield(user)
    }

    func signOut() async throws {
        signOutCallCount += 1
        stubbedUser = nil
        continuation.yield(nil)
    }
}
```

`ios/PainelFinanceiroTests/AuthServiceMockTests.swift`:

```swift
import XCTest
@testable import PainelFinanceiro

final class AuthServiceMockTests: XCTestCase {
    func test_signIn_success_recordsCallAndYieldsUser() async throws {
        let mock = AuthServiceMock()
        var iterator = mock.userChanges.makeAsyncIterator()

        try await mock.signIn(email: "a@b.com", password: "secret")

        XCTAssertEqual(mock.signInCalls.first?.email, "a@b.com")
        let yielded = try await XCTUnwrap(iterator.next())
        XCTAssertEqual(yielded?.email, "a@b.com")
    }

    func test_signIn_failure_throwsConfiguredErrorAndDoesNotStubUser() async {
        let mock = AuthServiceMock()
        mock.signInError = StubError(errorDescription: "Invalid login credentials")

        do {
            try await mock.signIn(email: "a@b.com", password: "wrong")
            XCTFail("Deveria lançar erro")
        } catch {
            XCTAssertNil(mock.stubbedUser)
        }
    }

    func test_signOut_clearsUserAndYieldsNil() async throws {
        let mock = AuthServiceMock()
        mock.stubbedUser = AuthUser(id: UUID(), email: "a@b.com")
        var iterator = mock.userChanges.makeAsyncIterator()

        try await mock.signOut()

        XCTAssertEqual(mock.signOutCallCount, 1)
        let yielded = try await XCTUnwrap(iterator.next())
        XCTAssertNil(yielded)
    }
}
```

- [ ] **Step 2: Run and verify it fails**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/AuthServiceMockTests | tail -30`
Expected: FAIL — `AuthUser`/`AuthServicing` do not exist.

- [ ] **Step 3: Implement `AuthUser`, `AuthServicing`, and `LiveAuthService`**

`ios/PainelFinanceiro/Core/Auth/AuthUser.swift`:

```swift
import Foundation

struct AuthUser: Equatable {
    let id: UUID
    let email: String?
}
```

`ios/PainelFinanceiro/Core/Auth/AuthServicing.swift`:

```swift
protocol AuthServicing {
    var userChanges: AsyncStream<AuthUser?> { get }
    func currentUser() async -> AuthUser?
    func signIn(email: String, password: String) async throws
    func signUp(email: String, password: String) async throws
    func signOut() async throws
}
```

`ios/PainelFinanceiro/Core/Auth/LiveAuthService.swift`:

```swift
import Foundation
import Supabase

final class LiveAuthService: AuthServicing {
    private let client: SupabaseClient

    init(client: SupabaseClient = .shared) {
        self.client = client
    }

    var userChanges: AsyncStream<AuthUser?> {
        AsyncStream { continuation in
            let task = Task {
                for await (_, session) in client.auth.authStateChanges {
                    continuation.yield(session.map { AuthUser(id: $0.user.id, email: $0.user.email) })
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    func currentUser() async -> AuthUser? {
        guard let session = try? await client.auth.session else { return nil }
        return AuthUser(id: session.user.id, email: session.user.email)
    }

    func signIn(email: String, password: String) async throws {
        try await client.auth.signIn(email: email, password: password)
    }

    func signUp(email: String, password: String) async throws {
        try await client.auth.signUp(email: email, password: password)
    }

    func signOut() async throws {
        try await client.auth.signOut()
    }
}
```

- [ ] **Step 4: Run and verify it passes**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/AuthServiceMockTests | tail -30`
Expected: PASS, all 3 tests green. If `supabase-swift`'s exact `auth.signIn`/`auth.signUp`/`authStateChanges` signatures differ slightly from above (SDK minor-version drift), adjust `LiveAuthService` to match the installed version's API — the mock and protocol (what the tests and every other task depend on) do not change.

- [ ] **Step 5: Commit**

```bash
git add ios/PainelFinanceiro/Core/Auth/AuthUser.swift ios/PainelFinanceiro/Core/Auth/AuthServicing.swift \
  ios/PainelFinanceiro/Core/Auth/LiveAuthService.swift ios/PainelFinanceiroTests/Support/AuthServiceMock.swift \
  ios/PainelFinanceiroTests/AuthServiceMockTests.swift
git commit -m "feat(ios): add AuthServicing protocol, live Supabase implementation, and test mock"
```

---

### Task 5: `AuthState` (session observation)

**Files:**
- Create: `ios/PainelFinanceiro/Core/Auth/AuthState.swift`
- Test: `ios/PainelFinanceiroTests/AuthStateTests.swift`

**Interfaces:**
- Consumes: `AuthServicing` (Task 4).
- Produces: `@MainActor @Observable final class AuthState { var currentUser: AuthUser? (read-only); var isAuthenticated: Bool; init(authService: AuthServicing); func start() async; func signOut() async throws }`.

- [ ] **Step 1: Write the failing test**

`ios/PainelFinanceiroTests/AuthStateTests.swift`:

```swift
import XCTest
@testable import PainelFinanceiro

@MainActor
final class AuthStateTests: XCTestCase {
    func test_start_setsCurrentUserFromService() async {
        let mock = AuthServiceMock()
        mock.stubbedUser = AuthUser(id: UUID(), email: "a@b.com")
        let state = AuthState(authService: mock)

        await state.start()

        XCTAssertTrue(state.isAuthenticated)
        XCTAssertEqual(state.currentUser, mock.stubbedUser)
    }

    func test_start_withNoSession_isNotAuthenticated() async {
        let mock = AuthServiceMock()
        let state = AuthState(authService: mock)

        await state.start()

        XCTAssertFalse(state.isAuthenticated)
    }

    func test_signInOnService_updatesAuthStateViaUserChanges() async throws {
        let mock = AuthServiceMock()
        let state = AuthState(authService: mock)
        await state.start()
        XCTAssertFalse(state.isAuthenticated)

        try await mock.signIn(email: "a@b.com", password: "secret")
        try await Task.sleep(nanoseconds: 100_000_000)

        XCTAssertTrue(state.isAuthenticated)
    }
}
```

- [ ] **Step 2: Run and verify it fails**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/AuthStateTests | tail -30`
Expected: FAIL — `AuthState` does not exist.

- [ ] **Step 3: Implement `AuthState`**

`ios/PainelFinanceiro/Core/Auth/AuthState.swift`:

```swift
import Observation

@MainActor
@Observable
final class AuthState {
    private(set) var currentUser: AuthUser?
    private let authService: AuthServicing
    private var observationTask: Task<Void, Never>?

    var isAuthenticated: Bool { currentUser != nil }

    init(authService: AuthServicing) {
        self.authService = authService
    }

    func start() async {
        currentUser = await authService.currentUser()
        observationTask?.cancel()
        observationTask = Task { [weak self] in
            guard let self else { return }
            for await user in self.authService.userChanges {
                self.currentUser = user
            }
        }
    }

    func signOut() async throws {
        try await authService.signOut()
    }
}
```

- [ ] **Step 4: Run and verify it passes**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/AuthStateTests | tail -30`
Expected: PASS, all 3 tests green.

- [ ] **Step 5: Commit**

```bash
git add ios/PainelFinanceiro/Core/Auth/AuthState.swift ios/PainelFinanceiroTests/AuthStateTests.swift
git commit -m "feat(ios): add AuthState observable session wrapper"
```

---

### Task 6: Household models and `HouseholdRepositoring`

**Files:**
- Create: `ios/PainelFinanceiro/Models/Household.swift`
- Create: `ios/PainelFinanceiro/Models/HouseholdMember.swift`
- Create: `ios/PainelFinanceiro/Models/HouseholdRepositoring.swift`
- Create: `ios/PainelFinanceiroTests/Support/HouseholdRepositoryMock.swift`
- Test: `ios/PainelFinanceiroTests/HouseholdRepositoryMockTests.swift`

**Interfaces:**
- Consumes: `SupabaseClient.shared` (Task 2).
- Produces: `Household { id: UUID, name: String, createdAt: Date }`, `HouseholdMember { householdId: UUID, userId: UUID, role: String, createdAt: Date }`, `protocol HouseholdRepositoring { func fetchMembership(userID: UUID) async throws -> HouseholdMember?; func createOwnHousehold(name: String, ownerID: UUID) async throws -> Household }`, `LiveHouseholdRepository: HouseholdRepositoring`, `HouseholdRepositoryMock: HouseholdRepositoring` (test target).

- [ ] **Step 1: Write the failing test for the mock's own behavior**

`ios/PainelFinanceiroTests/Support/HouseholdRepositoryMock.swift`:

```swift
import Foundation
@testable import PainelFinanceiro

final class HouseholdRepositoryMock: HouseholdRepositoring {
    private(set) var createCalls: [(name: String, ownerID: UUID)] = []
    var createError: Error?
    var membershipToReturn: HouseholdMember?

    func fetchMembership(userID: UUID) async throws -> HouseholdMember? {
        membershipToReturn
    }

    func createOwnHousehold(name: String, ownerID: UUID) async throws -> Household {
        createCalls.append((name, ownerID))
        if let createError { throw createError }
        return Household(id: UUID(), name: name, createdAt: Date())
    }
}
```

`ios/PainelFinanceiroTests/HouseholdRepositoryMockTests.swift`:

```swift
import XCTest
@testable import PainelFinanceiro

final class HouseholdRepositoryMockTests: XCTestCase {
    func test_createOwnHousehold_recordsCallAndReturnsHousehold() async throws {
        let mock = HouseholdRepositoryMock()
        let ownerID = UUID()

        let household = try await mock.createOwnHousehold(name: "Família Franco", ownerID: ownerID)

        XCTAssertEqual(household.name, "Família Franco")
        XCTAssertEqual(mock.createCalls.first?.name, "Família Franco")
        XCTAssertEqual(mock.createCalls.first?.ownerID, ownerID)
    }

    func test_fetchMembership_returnsConfiguredValue() async throws {
        let mock = HouseholdRepositoryMock()
        let member = HouseholdMember(householdId: UUID(), userId: UUID(), role: "owner", createdAt: Date())
        mock.membershipToReturn = member

        let result = try await mock.fetchMembership(userID: member.userId)

        XCTAssertEqual(result, member)
    }
}
```

- [ ] **Step 2: Run and verify it fails**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/HouseholdRepositoryMockTests | tail -30`
Expected: FAIL — `Household`/`HouseholdMember`/`HouseholdRepositoring` do not exist.

- [ ] **Step 3: Implement the models and live repository**

`ios/PainelFinanceiro/Models/Household.swift`:

```swift
import Foundation

struct Household: Codable, Equatable, Identifiable {
    let id: UUID
    var name: String
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id, name
        case createdAt = "created_at"
    }
}
```

`ios/PainelFinanceiro/Models/HouseholdMember.swift`:

```swift
import Foundation

struct HouseholdMember: Codable, Equatable {
    let householdId: UUID
    let userId: UUID
    let role: String
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case householdId = "household_id"
        case userId = "user_id"
        case role
        case createdAt = "created_at"
    }
}
```

`ios/PainelFinanceiro/Models/HouseholdRepositoring.swift`:

```swift
import Foundation
import Supabase

protocol HouseholdRepositoring {
    func fetchMembership(userID: UUID) async throws -> HouseholdMember?
    func createOwnHousehold(name: String, ownerID: UUID) async throws -> Household
}

private struct HouseholdInsert: Encodable {
    let id: UUID
    let name: String
}

private struct HouseholdMemberInsert: Encodable {
    let householdId: UUID
    let userId: UUID
    let role: String

    enum CodingKeys: String, CodingKey {
        case householdId = "household_id"
        case userId = "user_id"
        case role
    }
}

final class LiveHouseholdRepository: HouseholdRepositoring {
    private let client: SupabaseClient

    init(client: SupabaseClient = .shared) {
        self.client = client
    }

    func fetchMembership(userID: UUID) async throws -> HouseholdMember? {
        let members: [HouseholdMember] = try await client
            .from("household_members")
            .select()
            .eq("user_id", value: userID)
            .limit(1)
            .execute()
            .value
        return members.first
    }

    // Espelha create-household-form.tsx: UUID gerado no cliente, sem
    // `.select()` no insert de households (RETURNING é bloqueado pela
    // policy de SELECT antes de existir a linha em household_members).
    func createOwnHousehold(name: String, ownerID: UUID) async throws -> Household {
        let householdID = UUID()
        try await client
            .from("households")
            .insert(HouseholdInsert(id: householdID, name: name))
            .execute()
        try await client
            .from("household_members")
            .insert(HouseholdMemberInsert(householdId: householdID, userId: ownerID, role: "owner"))
            .execute()
        return Household(id: householdID, name: name, createdAt: Date())
    }
}
```

- [ ] **Step 4: Run and verify it passes**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/HouseholdRepositoryMockTests | tail -30`
Expected: PASS, both tests green. Adjust `LiveHouseholdRepository`'s exact PostgREST call syntax if the installed `supabase-swift` version differs — the protocol and mock stay unchanged.

- [ ] **Step 5: Commit**

```bash
git add ios/PainelFinanceiro/Models/Household.swift ios/PainelFinanceiro/Models/HouseholdMember.swift \
  ios/PainelFinanceiro/Models/HouseholdRepositoring.swift ios/PainelFinanceiroTests/Support/HouseholdRepositoryMock.swift \
  ios/PainelFinanceiroTests/HouseholdRepositoryMockTests.swift
git commit -m "feat(ios): add Household models and HouseholdRepositoring"
```

---

### Task 7: `LoginViewModel` + `LoginView`

**Files:**
- Create: `ios/PainelFinanceiro/Features/Auth/LoginViewModel.swift`
- Create: `ios/PainelFinanceiro/Features/Auth/LoginView.swift`
- Test: `ios/PainelFinanceiroTests/LoginViewModelTests.swift`

**Interfaces:**
- Consumes: `AuthServicing` (Task 4), `AuthErrorMapper` (Task 3), `AuthServiceMock`/`StubError` (test support).
- Produces: `@MainActor @Observable final class LoginViewModel { var email: String; var password: String; var isLoading: Bool (read-only); var errorMessage: String? (read-only); init(authService: AuthServicing); func signIn() async }`, `struct LoginView: View`.

- [ ] **Step 1: Write the failing test**

`ios/PainelFinanceiroTests/LoginViewModelTests.swift`:

```swift
import XCTest
@testable import PainelFinanceiro

@MainActor
final class LoginViewModelTests: XCTestCase {
    func test_signIn_success_clearsErrorAndCallsService() async {
        let mock = AuthServiceMock()
        let viewModel = LoginViewModel(authService: mock)
        viewModel.email = "a@b.com"
        viewModel.password = "secret"

        await viewModel.signIn()

        XCTAssertNil(viewModel.errorMessage)
        XCTAssertEqual(mock.signInCalls.first?.email, "a@b.com")
        XCTAssertEqual(mock.signInCalls.first?.password, "secret")
        XCTAssertFalse(viewModel.isLoading)
    }

    func test_signIn_failure_setsPortugueseErrorMessage() async {
        let mock = AuthServiceMock()
        mock.signInError = StubError(errorDescription: "Invalid login credentials")
        let viewModel = LoginViewModel(authService: mock)
        viewModel.email = "a@b.com"
        viewModel.password = "wrong"

        await viewModel.signIn()

        XCTAssertEqual(viewModel.errorMessage, "E-mail ou senha incorretos.")
        XCTAssertFalse(viewModel.isLoading)
    }
}
```

- [ ] **Step 2: Run and verify it fails**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/LoginViewModelTests | tail -30`
Expected: FAIL — `LoginViewModel` does not exist.

- [ ] **Step 3: Implement `LoginViewModel` and `LoginView`**

`ios/PainelFinanceiro/Features/Auth/LoginViewModel.swift`:

```swift
import Observation

@MainActor
@Observable
final class LoginViewModel {
    var email = ""
    var password = ""
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    private let authService: AuthServicing

    init(authService: AuthServicing) {
        self.authService = authService
    }

    func signIn() async {
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }
        do {
            try await authService.signIn(email: email, password: password)
        } catch {
            errorMessage = AuthErrorMapper.message(for: error)
        }
    }
}
```

`ios/PainelFinanceiro/Features/Auth/LoginView.swift`:

```swift
import SwiftUI

struct LoginView: View {
    @State private var viewModel: LoginViewModel

    init(authService: AuthServicing) {
        _viewModel = State(initialValue: LoginViewModel(authService: authService))
    }

    var body: some View {
        Form {
            Section {
                TextField("E-mail", text: $viewModel.email)
                    .textContentType(.username)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                SecureField("Senha", text: $viewModel.password)
                    .textContentType(.password)
            }
            if let errorMessage = viewModel.errorMessage {
                Text(errorMessage).foregroundStyle(.red)
            }
            Button {
                Task { await viewModel.signIn() }
            } label: {
                if viewModel.isLoading {
                    ProgressView()
                } else {
                    Text("Entrar")
                }
            }
            .disabled(viewModel.isLoading || viewModel.email.isEmpty || viewModel.password.isEmpty)
        }
        .navigationTitle("Entrar")
    }
}
```

- [ ] **Step 4: Run and verify it passes**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/LoginViewModelTests | tail -30`
Expected: PASS, both tests green. Also run the full build (`xcodebuild build ...`) to confirm `LoginView` compiles.

- [ ] **Step 5: Commit**

```bash
git add ios/PainelFinanceiro/Features/Auth/LoginViewModel.swift ios/PainelFinanceiro/Features/Auth/LoginView.swift \
  ios/PainelFinanceiroTests/LoginViewModelTests.swift
git commit -m "feat(ios): add LoginViewModel and LoginView"
```

---

### Task 8: `SignUpViewModel` + `SignUpView`

**Files:**
- Create: `ios/PainelFinanceiro/Features/Auth/SignUpViewModel.swift`
- Create: `ios/PainelFinanceiro/Features/Auth/SignUpView.swift`
- Test: `ios/PainelFinanceiroTests/SignUpViewModelTests.swift`

**Interfaces:**
- Consumes: `AuthServicing` (Task 4), `AuthErrorMapper` (Task 3).
- Produces: `@MainActor @Observable final class SignUpViewModel { var email: String; var password: String; var confirmPassword: String; var isLoading: Bool (read-only); var errorMessage: String? (read-only); init(authService: AuthServicing); func signUp() async }`, `struct SignUpView: View`.

- [ ] **Step 1: Write the failing test**

`ios/PainelFinanceiroTests/SignUpViewModelTests.swift`:

```swift
import XCTest
@testable import PainelFinanceiro

@MainActor
final class SignUpViewModelTests: XCTestCase {
    func test_signUp_success_callsServiceWithEmailAndPassword() async {
        let mock = AuthServiceMock()
        let viewModel = SignUpViewModel(authService: mock)
        viewModel.email = "a@b.com"
        viewModel.password = "secret123"
        viewModel.confirmPassword = "secret123"

        await viewModel.signUp()

        XCTAssertNil(viewModel.errorMessage)
        XCTAssertEqual(mock.signUpCalls.first?.email, "a@b.com")
        XCTAssertEqual(mock.signUpCalls.first?.password, "secret123")
    }

    func test_signUp_mismatchedPasswords_doesNotCallServiceAndSetsError() async {
        let mock = AuthServiceMock()
        let viewModel = SignUpViewModel(authService: mock)
        viewModel.email = "a@b.com"
        viewModel.password = "secret123"
        viewModel.confirmPassword = "different"

        await viewModel.signUp()

        XCTAssertEqual(viewModel.errorMessage, "As senhas não coincidem.")
        XCTAssertTrue(mock.signUpCalls.isEmpty)
    }

    func test_signUp_failure_setsPortugueseErrorMessage() async {
        let mock = AuthServiceMock()
        mock.signUpError = StubError(errorDescription: "User already registered")
        let viewModel = SignUpViewModel(authService: mock)
        viewModel.email = "a@b.com"
        viewModel.password = "secret123"
        viewModel.confirmPassword = "secret123"

        await viewModel.signUp()

        XCTAssertEqual(viewModel.errorMessage, "Este e-mail já está cadastrado.")
    }
}
```

- [ ] **Step 2: Run and verify it fails**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/SignUpViewModelTests | tail -30`
Expected: FAIL — `SignUpViewModel` does not exist.

- [ ] **Step 3: Implement `SignUpViewModel` and `SignUpView`**

`ios/PainelFinanceiro/Features/Auth/SignUpViewModel.swift`:

```swift
import Observation

@MainActor
@Observable
final class SignUpViewModel {
    var email = ""
    var password = ""
    var confirmPassword = ""
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    private let authService: AuthServicing

    init(authService: AuthServicing) {
        self.authService = authService
    }

    func signUp() async {
        errorMessage = nil
        guard password == confirmPassword else {
            errorMessage = "As senhas não coincidem."
            return
        }
        isLoading = true
        defer { isLoading = false }
        do {
            try await authService.signUp(email: email, password: password)
        } catch {
            errorMessage = AuthErrorMapper.message(for: error)
        }
    }
}
```

`ios/PainelFinanceiro/Features/Auth/SignUpView.swift`:

```swift
import SwiftUI

struct SignUpView: View {
    @State private var viewModel: SignUpViewModel

    init(authService: AuthServicing) {
        _viewModel = State(initialValue: SignUpViewModel(authService: authService))
    }

    var body: some View {
        Form {
            Section {
                TextField("E-mail", text: $viewModel.email)
                    .textContentType(.username)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                SecureField("Senha", text: $viewModel.password)
                    .textContentType(.newPassword)
                SecureField("Confirmar senha", text: $viewModel.confirmPassword)
                    .textContentType(.newPassword)
            }
            if let errorMessage = viewModel.errorMessage {
                Text(errorMessage).foregroundStyle(.red)
            }
            Button {
                Task { await viewModel.signUp() }
            } label: {
                if viewModel.isLoading {
                    ProgressView()
                } else {
                    Text("Criar conta")
                }
            }
            .disabled(viewModel.isLoading || viewModel.email.isEmpty || viewModel.password.isEmpty)
        }
        .navigationTitle("Criar conta")
    }
}
```

- [ ] **Step 4: Run and verify it passes**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/SignUpViewModelTests | tail -30`
Expected: PASS, all 3 tests green.

- [ ] **Step 5: Commit**

```bash
git add ios/PainelFinanceiro/Features/Auth/SignUpViewModel.swift ios/PainelFinanceiro/Features/Auth/SignUpView.swift \
  ios/PainelFinanceiroTests/SignUpViewModelTests.swift
git commit -m "feat(ios): add SignUpViewModel and SignUpView"
```

---

### Task 9: `CreateHouseholdViewModel` + `CreateHouseholdView`

**Files:**
- Create: `ios/PainelFinanceiro/Features/Onboarding/CreateHouseholdViewModel.swift`
- Create: `ios/PainelFinanceiro/Features/Onboarding/CreateHouseholdView.swift`
- Test: `ios/PainelFinanceiroTests/CreateHouseholdViewModelTests.swift`

**Interfaces:**
- Consumes: `HouseholdRepositoring` (Task 6), `HouseholdRepositoryMock` (test support), `AuthErrorMapper` (Task 3).
- Produces: `@MainActor @Observable final class CreateHouseholdViewModel { var name: String; var isLoading: Bool (read-only); var errorMessage: String? (read-only); init(repository: HouseholdRepositoring, ownerID: UUID); func create() async -> Household? }`, `struct CreateHouseholdView: View`.

- [ ] **Step 1: Write the failing test**

`ios/PainelFinanceiroTests/CreateHouseholdViewModelTests.swift`:

```swift
import XCTest
@testable import PainelFinanceiro

@MainActor
final class CreateHouseholdViewModelTests: XCTestCase {
    func test_create_success_returnsHouseholdAndClearsError() async {
        let mock = HouseholdRepositoryMock()
        let ownerID = UUID()
        let viewModel = CreateHouseholdViewModel(repository: mock, ownerID: ownerID)
        viewModel.name = "  Família Franco  "

        let household = await viewModel.create()

        XCTAssertEqual(household?.name, "Família Franco")
        XCTAssertEqual(mock.createCalls.first?.name, "Família Franco")
        XCTAssertEqual(mock.createCalls.first?.ownerID, ownerID)
        XCTAssertNil(viewModel.errorMessage)
    }

    func test_create_blankName_doesNotCallRepositoryAndSetsError() async {
        let mock = HouseholdRepositoryMock()
        let viewModel = CreateHouseholdViewModel(repository: mock, ownerID: UUID())
        viewModel.name = "   "

        let household = await viewModel.create()

        XCTAssertNil(household)
        XCTAssertEqual(viewModel.errorMessage, "Informe o nome da família.")
        XCTAssertTrue(mock.createCalls.isEmpty)
    }

    func test_create_failure_setsErrorMessage() async {
        let mock = HouseholdRepositoryMock()
        mock.createError = StubError(errorDescription: "network error")
        let viewModel = CreateHouseholdViewModel(repository: mock, ownerID: UUID())
        viewModel.name = "Família Franco"

        let household = await viewModel.create()

        XCTAssertNil(household)
        XCTAssertNotNil(viewModel.errorMessage)
    }
}
```

- [ ] **Step 2: Run and verify it fails**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/CreateHouseholdViewModelTests | tail -30`
Expected: FAIL — `CreateHouseholdViewModel` does not exist.

- [ ] **Step 3: Implement `CreateHouseholdViewModel` and `CreateHouseholdView`**

`ios/PainelFinanceiro/Features/Onboarding/CreateHouseholdViewModel.swift`:

```swift
import Foundation
import Observation

@MainActor
@Observable
final class CreateHouseholdViewModel {
    var name = ""
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    private let repository: HouseholdRepositoring
    private let ownerID: UUID

    init(repository: HouseholdRepositoring, ownerID: UUID) {
        self.repository = repository
        self.ownerID = ownerID
    }

    func create() async -> Household? {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            errorMessage = "Informe o nome da família."
            return nil
        }
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }
        do {
            return try await repository.createOwnHousehold(name: trimmedName, ownerID: ownerID)
        } catch {
            errorMessage = AuthErrorMapper.message(for: error)
            return nil
        }
    }
}
```

`ios/PainelFinanceiro/Features/Onboarding/CreateHouseholdView.swift`:

```swift
import SwiftUI

struct CreateHouseholdView: View {
    @State private var viewModel: CreateHouseholdViewModel
    var onSuccess: (Household) -> Void

    init(repository: HouseholdRepositoring, ownerID: UUID, onSuccess: @escaping (Household) -> Void) {
        _viewModel = State(initialValue: CreateHouseholdViewModel(repository: repository, ownerID: ownerID))
        self.onSuccess = onSuccess
    }

    var body: some View {
        Form {
            Section("Nome da família") {
                TextField("Ex: Família Franco", text: $viewModel.name)
            }
            if let errorMessage = viewModel.errorMessage {
                Text(errorMessage).foregroundStyle(.red)
            }
            Button {
                Task {
                    if let household = await viewModel.create() {
                        onSuccess(household)
                    }
                }
            } label: {
                if viewModel.isLoading {
                    ProgressView()
                } else {
                    Text("Criar família")
                }
            }
            .disabled(viewModel.isLoading)
        }
        .navigationTitle("Bem-vindo")
    }
}
```

- [ ] **Step 4: Run and verify it passes**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/CreateHouseholdViewModelTests | tail -30`
Expected: PASS, all 3 tests green.

- [ ] **Step 5: Commit**

```bash
git add ios/PainelFinanceiro/Features/Onboarding/CreateHouseholdViewModel.swift \
  ios/PainelFinanceiro/Features/Onboarding/CreateHouseholdView.swift \
  ios/PainelFinanceiroTests/CreateHouseholdViewModelTests.swift
git commit -m "feat(ios): add CreateHouseholdViewModel and CreateHouseholdView"
```

---

### Task 10: `SessionRouter`, `RootView`, and real app entry point

**Files:**
- Create: `ios/PainelFinanceiro/App/SessionRouter.swift`
- Create: `ios/PainelFinanceiro/App/RootView.swift`
- Create: `ios/PainelFinanceiro/App/MainPlaceholderView.swift`
- Modify: `ios/PainelFinanceiro/App/PainelFinanceiroApp.swift` (replace the Task 1 placeholder)
- Test: `ios/PainelFinanceiroTests/SessionRouterTests.swift`

**Interfaces:**
- Consumes: `AuthState` (Task 5), `AuthServicing`/`LiveAuthService` (Task 4), `HouseholdRepositoring`/`LiveHouseholdRepository` (Task 6), `LoginView` (Task 7), `SignUpView` (Task 8), `CreateHouseholdView` (Task 9).
- Produces: `enum RootDestination: Equatable { case login, onboarding, main }`, `enum SessionRouter { static func destination(isAuthenticated: Bool, hasHousehold: Bool) -> RootDestination }`, `struct RootView: View`, wired `PainelFinanceiroApp`.

- [ ] **Step 1: Write the failing test**

`ios/PainelFinanceiroTests/SessionRouterTests.swift`:

```swift
import XCTest
@testable import PainelFinanceiro

final class SessionRouterTests: XCTestCase {
    func test_notAuthenticated_goesToLogin() {
        XCTAssertEqual(SessionRouter.destination(isAuthenticated: false, hasHousehold: false), .login)
    }

    func test_notAuthenticated_ignoresHouseholdFlag_goesToLogin() {
        XCTAssertEqual(SessionRouter.destination(isAuthenticated: false, hasHousehold: true), .login)
    }

    func test_authenticatedWithoutHousehold_goesToOnboarding() {
        XCTAssertEqual(SessionRouter.destination(isAuthenticated: true, hasHousehold: false), .onboarding)
    }

    func test_authenticatedWithHousehold_goesToMain() {
        XCTAssertEqual(SessionRouter.destination(isAuthenticated: true, hasHousehold: true), .main)
    }
}
```

- [ ] **Step 2: Run and verify it fails**

Run: `xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/SessionRouterTests | tail -30`
Expected: FAIL — `SessionRouter` does not exist.

- [ ] **Step 3: Implement `SessionRouter`, `RootView`, `MainPlaceholderView`, and wire the app entry point**

`ios/PainelFinanceiro/App/SessionRouter.swift`:

```swift
enum RootDestination: Equatable {
    case login
    case onboarding
    case main
}

enum SessionRouter {
    static func destination(isAuthenticated: Bool, hasHousehold: Bool) -> RootDestination {
        guard isAuthenticated else { return .login }
        return hasHousehold ? .main : .onboarding
    }
}
```

`ios/PainelFinanceiro/App/MainPlaceholderView.swift`:

```swift
import SwiftUI

struct MainPlaceholderView: View {
    let authState: AuthState

    var body: some View {
        VStack(spacing: 16) {
            Text("Painel Financeiro").font(.title)
            Text("App principal chega no Spec 2/3.").foregroundStyle(.secondary)
            Button("Sair") {
                Task { try? await authState.signOut() }
            }
        }
        .padding()
    }
}
```

`ios/PainelFinanceiro/App/RootView.swift`:

```swift
import SwiftUI

struct RootView: View {
    let authService: AuthServicing
    let householdRepository: HouseholdRepositoring
    @Environment(AuthState.self) private var authState
    @State private var hasHousehold = false
    @State private var showSignUp = false

    var body: some View {
        let destination = SessionRouter.destination(
            isAuthenticated: authState.isAuthenticated,
            hasHousehold: hasHousehold
        )

        Group {
            switch destination {
            case .login:
                NavigationStack {
                    VStack {
                        LoginView(authService: authService)
                        Button(showSignUp ? "" : "Criar conta") { showSignUp = true }
                    }
                    .navigationDestination(isPresented: $showSignUp) {
                        SignUpView(authService: authService)
                    }
                }
            case .onboarding:
                NavigationStack {
                    CreateHouseholdView(
                        repository: householdRepository,
                        ownerID: authState.currentUser?.id ?? UUID(),
                        onSuccess: { _ in hasHousehold = true }
                    )
                }
            case .main:
                MainPlaceholderView(authState: authState)
            }
        }
        .task(id: authState.currentUser) {
            await refreshHousehold()
        }
    }

    private func refreshHousehold() async {
        guard let userID = authState.currentUser?.id else {
            hasHousehold = false
            return
        }
        hasHousehold = (try? await householdRepository.fetchMembership(userID: userID))?.self != nil
    }
}
```

`ios/PainelFinanceiro/App/PainelFinanceiroApp.swift` (replaces the Task 1 placeholder):

```swift
import SwiftUI

@main
struct PainelFinanceiroApp: App {
    private let authService: AuthServicing = LiveAuthService()
    private let householdRepository: HouseholdRepositoring = LiveHouseholdRepository()
    @State private var authState: AuthState

    init() {
        _authState = State(initialValue: AuthState(authService: LiveAuthService()))
    }

    var body: some Scene {
        WindowGroup {
            RootView(authService: authService, householdRepository: householdRepository)
                .environment(authState)
                .task { await authState.start() }
        }
    }
}
```

- [ ] **Step 4: Run and verify it passes**

Run:
```bash
xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:PainelFinanceiroTests/SessionRouterTests | tail -30
xcodebuild test -project ios/PainelFinanceiro.xcodeproj -scheme PainelFinanceiro \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' | tail -40
```
Expected: `SessionRouterTests` all 4 pass; full test suite (all tasks 1-10) passes; `BUILD SUCCEEDED`.

- [ ] **Step 5: Manual verification against a real Supabase project**

This is the one thing TDD can't cover — an actual network round trip. Document (don't skip) manual verification:

1. Fill `ios/Config/Secrets.xcconfig` with a real Supabase project's URL/anon key (same project used by the web app, or a scratch project — either works since RLS isolates by household).
2. Run `xcodegen generate` again if `Secrets.xcconfig` values changed after the project was generated.
3. Open `ios/PainelFinanceiro.xcodeproj` in Xcode, run on the "iPhone 17 Pro" simulator.
4. Verify: sign up with a new email/password → lands on "Bem-vindo" (Onboarding) → create a household → lands on the Main placeholder → tap "Sair" → returns to Login → sign in with the same credentials → lands directly on Main (skips onboarding, since `household_members` now has a row).
5. Note the result in the task's commit message or PR description.

- [ ] **Step 6: Commit**

```bash
git add ios/PainelFinanceiro/App/SessionRouter.swift ios/PainelFinanceiro/App/RootView.swift \
  ios/PainelFinanceiro/App/MainPlaceholderView.swift ios/PainelFinanceiro/App/PainelFinanceiroApp.swift \
  ios/PainelFinanceiroTests/SessionRouterTests.swift
git commit -m "feat(ios): wire SessionRouter, RootView, and app entry point end-to-end"
```

---

## Self-Review Notes

- **Spec coverage:** module layout ✓ (Task 1/File Structure), Supabase config/secrets handling ✓ (Task 1-2), `supabase-swift` SDK decision ✓ (Task 4/6), auth flow (login/signup/session/keychain via SDK) ✓ (Task 4/5/7/8), onboarding scope limited to own-household creation (invite redemption explicitly deferred to Spec 4) ✓ (Task 9), error handling in pt-BR ✓ (Task 3/7/8/9), testing strategy (protocol + mock, no UI tests) ✓ (all tasks), out-of-scope items (Face ID, StoreKit, design system, navigation) correctly left untouched.
- **Placeholder scan:** none found — every step has concrete code or an exact shell command.
- **Type consistency:** `AuthUser`, `AuthServicing`, `HouseholdRepositoring`, `Household`, `HouseholdMember`, `AuthErrorMapper.message(for:)` are defined once (Tasks 3/4/6) and reused with identical signatures in Tasks 5, 7, 8, 9, 10.

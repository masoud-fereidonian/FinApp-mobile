import SwiftUI
import LocalAuthentication

private let accent = Color(red: 0.28, green: 0.91, blue: 0.77)
private let navy = Color(red: 0.035, green: 0.075, blue: 0.12)

@MainActor
final class Wallet: ObservableObject {
    @Published var snapshot: Snapshot?
    @Published var busy = false
    @Published var message: String?
    @Published var locked = false
    @Published var demo = false
    @Published var updated = Date()
    private var token: String?
    private var generation = UUID()
    private let api = CashVoyaAPI()

    func load(email: String = "", password: String = "", sync: Bool = false) async {
        guard !busy, !demo, !locked else { return }
        busy = true
        message = nil
        let current = generation
        defer { if current == generation { busy = false } }
        do {
            let auth: String
            if let token { auth = token }
            else { auth = try await api.signIn(email: email, password: password) }
            guard current == generation else { return }
            let data = try await api.dashboard(token: auth, sync: sync)
            guard current == generation else { return }
            token = auth
            updated = Date()
            snapshot = data
        } catch {
            guard generation == current else { return }
            if case ServiceError.expired = error { signOut() }
            message = (error as? ServiceError)?.errorDescription ?? ServiceError.unavailable.errorDescription
        }
    }

    func showSample() {
        guard !busy else { return }
        do {
            guard let url = Bundle.main.url(forResource: "Sample", withExtension: "json")
            else { throw ServiceError.unavailable }
            snapshot = try JSONDecoder().decode(Snapshot.self, from: Data(contentsOf: url))
            demo = true
        } catch { message = "Could not open sample data." }
    }

    func signOut() {
        generation = UUID()
        token = nil
        snapshot = nil
        demo = false
        locked = false
        message = nil
        busy = false
    }

    func unlock() async {
        let current = generation
        let context = LAContext()
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: nil) else {
            signOut()
            return
        }
        let success = try? await context.evaluatePolicy(.deviceOwnerAuthentication,
            localizedReason: "View your CashVoya accounts")
        if current == generation && success == true { locked = false }
    }
}

struct ContentView: View {
    @Environment(\.scenePhase) private var phase
    @StateObject private var wallet = Wallet()

    var body: some View {
        ZStack {
            navy.ignoresSafeArea()
            if let data = wallet.snapshot {
                Dashboard(data: data)
                    .accessibilityHidden(wallet.locked || phase != .active)
                    .disabled(wallet.locked)
            } else {
                SignInView()
            }
            if wallet.locked || phase != .active {
                navy.ignoresSafeArea()
                VStack(spacing: 24) {
                    Brand()
                    if phase == .active && wallet.locked {
                        Button("Unlock CashVoya") { Task { await wallet.unlock() } }
                            .buttonStyle(.borderedProminent).foregroundColor(navy)
                        Button("Sign out", role: .destructive) { wallet.signOut() }
                    }
                }
            }
        }
        .environmentObject(wallet)
        .preferredColorScheme(.dark)
        .tint(accent)
        .onChange(of: phase) { state in
            if state == .background && !wallet.demo {
                if wallet.snapshot != nil { wallet.locked = true }
                else if wallet.busy { wallet.signOut() }
            }
        }
        .alert("CashVoya", isPresented: Binding(get: { wallet.message != nil && !wallet.locked },
                                             set: { if !$0 { wallet.message = nil } })) {
            Button("OK") { wallet.message = nil }
        } message: { Text(wallet.message ?? "") }
    }
}

private struct Brand: View {
    var body: some View {
        HStack(spacing: 12) {
            Image("Brand").resizable().frame(width: 52, height: 52).accessibilityHidden(true)
            Text("CashVoya").font(.largeTitle.bold())
        }
    }
}

private struct SignInView: View {
    @EnvironmentObject var wallet: Wallet
    @State private var email = ""
    @State private var password = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Brand().padding(.top, 48)
                Text("Your money at a glance.").font(.title2.bold())
                Text("Sign in to see your balances and recent activity.")
                    .foregroundStyle(.secondary)
                TextField("Email address", text: $email)
                    .textContentType(.username).keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never).autocorrectionDisabled()
                    .padding().background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
                SecureField("Password", text: $password)
                    .textContentType(.password)
                    .padding().background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
                Button {
                    let secret = password
                    password = ""
                    Task { await wallet.load(email: email.trimmingCharacters(in: .whitespacesAndNewlines), password: secret) }
                } label: {
                    HStack {
                        if wallet.busy { ProgressView().tint(navy) }
                        Text(wallet.busy ? "Signing in…" : "Sign in").bold()
                    }.frame(maxWidth: .infinity).padding(.vertical, 8)
                }
                .buttonStyle(.borderedProminent).foregroundColor(navy)
                .disabled(email.isEmpty || password.isEmpty || wallet.busy)
                Link("Forgot password?", destination: URL(string: "https://www.cashvoya.com/#forgot")!)
                Link("Create an account on CashVoya", destination: URL(string: "https://www.cashvoya.com/#signup")!)
                Divider()
                Button("Explore with sample data") { wallet.showSample() }.disabled(wallet.busy)
            }.padding(24).frame(maxWidth: 480)
        }
        .scrollDismissesKeyboard(.interactively)
    }
}

private struct Dashboard: View {
    @EnvironmentObject var wallet: Wallet
    let data: Snapshot
    @State private var search = ""
    @State private var hidden = false

    var body: some View {
        VStack(spacing: 0) {
            if wallet.demo {
                HStack {
                    Text("Sample data").font(.subheadline.bold())
                    Spacer()
                    Button("Exit demo") { wallet.signOut() }
                }.padding(.horizontal).padding(.vertical, 8).background(navy)
            }
            if wallet.busy { ProgressView().progressViewStyle(.linear) }
            TabView {
                NavigationStack {
                    List {
                        summary.listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
                        Section("Recent activity") {
                            entries(Array(data.sorted.prefix(5)))
                        }
                        if !wallet.demo {
                            Text("Updated \(wallet.updated.formatted(date: .abbreviated, time: .shortened))")
                                .font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                    .navigationTitle("Overview")
                    .toolbar {
                        Button { hidden.toggle() } label: {
                            Image(systemName: hidden ? "eye.slash" : "eye")
                        }.accessibilityLabel(hidden ? "Show amounts" : "Hide amounts")
                    }
                    .refreshable { await wallet.load() }
                }.tabItem { Label("Overview", systemImage: "chart.pie.fill") }
                NavigationStack {
                    List { entries(data.filtered(search)) }
                        .navigationTitle("Activity")
                        .searchable(text: $search, prompt: "Payee, category or account")
                        .refreshable { await wallet.load() }
                }.tabItem { Label("Activity", systemImage: "list.bullet.rectangle") }
                NavigationStack {
                    List {
                        Section("Balances") {
                            if data.active.isEmpty { Text("No active accounts yet.") }
                            ForEach(data.active) { account in
                                NavigationLink {
                                    List {
                                        LabeledContent("Balance", value: display(account.balance))
                                        Section("Activity") { entries(data.filtered("", accountID: account.id)) }
                                    }.navigationTitle(account.name)
                                } label: {
                                    row(account.name, account.institution ?? account.type.capitalized, account.balance)
                                }
                            }
                        }
                        if !wallet.demo {
                            Section {
                                if data.active.contains(where: { $0.source == "plaid" }) {
                                    Button("Sync bank transactions") { Task { await wallet.load(sync: true) } }
                                        .disabled(wallet.busy)
                                }
                                Link("Manage banks on CashVoya", destination: URL(string: "https://www.cashvoya.com/#login")!)
                            } footer: {
                                Text("Sign in on the website to link a bank in Accounts. Return here and pull down to refresh.")
                            }
                        }
                    }.navigationTitle("Accounts").refreshable { await wallet.load() }
                }.tabItem { Label("Accounts", systemImage: "building.columns.fill") }
                NavigationStack {
                    List {
                        Section {
                            Text(data.user.displayName).font(.headline)
                            if !wallet.demo {
                                Button("Lock now") { wallet.locked = true }
                                Text("CashVoya locks when you leave the app. Unlock with your iPhone or sign in again.")
                                    .foregroundStyle(.secondary).font(.footnote)
                            }
                        }
                        Section {
                            Link("Account security", destination: URL(string: "https://www.cashvoya.com/security.html")!)
                            Link("Getting started", destination: URL(string: "https://www.cashvoya.com/getting-started.html")!)
                        }
                        Button(wallet.demo ? "Exit demo" : "Sign out", role: .destructive) { wallet.signOut() }
                    }.navigationTitle("Profile")
                }.tabItem { Label("Profile", systemImage: "person.crop.circle") }
            }
        }
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Net worth · \(data.period.currency)").font(.subheadline.bold())
            Text(display(data.total())).font(.largeTitle.bold()).minimumScaleFactor(0.5).lineLimit(1)
            Divider().overlay(navy.opacity(0.3))
            LabeledContent("Assets", value: display(data.total { $0 > 0 }))
            LabeledContent("Debts", value: display(data.total { $0 < 0 }))
        }
        .monospacedDigit().foregroundStyle(navy, navy).padding(20)
        .background(LinearGradient(colors: [accent, Color(red: 0.60, green: 0.91, blue: 0.78)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 22))
    }

    private func display(_ money: Money) -> String { hidden ? "••••" : money.formatted }

    private func row(_ title: String, _ detail: String, _ money: Money) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.body.weight(.medium))
                Text(detail).foregroundStyle(.secondary).font(.caption)
            }
            Spacer()
            Text(display(money)).font(.subheadline.bold()).monospacedDigit()
        }.padding(.vertical, 4)
    }

    @ViewBuilder private func entries(_ items: [Entry]) -> some View {
        if items.isEmpty { Text("No matching transactions.").foregroundStyle(.secondary) }
        ForEach(items) { entry in
            NavigationLink {
                List {
                    LabeledContent("Amount", value: display(entry.amount))
                    LabeledContent("Date", value: entry.dateLabel)
                    LabeledContent("Account", value: data.account(entry))
                    LabeledContent("Category", value: data.category(entry))
                    LabeledContent("Status", value: entry.pending == true ? "Pending" : entry.status.capitalized)
                    if let notes = entry.notes, !notes.isEmpty { Section("Notes") { Text(notes) } }
                }.navigationTitle(entry.payee)
            } label: {
                row(entry.payee, "\(entry.dateLabel) · \(data.category(entry))", entry.amount)
            }
        }
    }
}

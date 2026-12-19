import Foundation

struct Money: Decodable {
    let amountMinor: Int64
    let currency: String

    var formatted: String {
        (Decimal(amountMinor) / 100).formatted(.currency(code: currency))
    }
}

struct Account: Decodable, Identifiable {
    let id, name, type: String
    let institution, mask, source: String?
    let balance: Money
    let isArchived: Bool
}

struct Entry: Decodable, Identifiable {
    let id, accountId, postedAt, payee, status: String
    let categoryId, notes: String?
    let pending: Bool?
    let amount: Money

    var dateLabel: String {
        let raw = String(postedAt.prefix(10))
        guard let date = try? Date(raw, strategy: .iso8601.year().month().day()) else { return raw }
        var format = Date.FormatStyle.dateTime.month(.abbreviated).day().year()
        format.timeZone = TimeZone(secondsFromGMT: 0)!
        return date.formatted(format)
    }
}

struct Snapshot: Decodable {
    struct Period: Decodable { let currency: String }
    struct User: Decodable { let displayName: String }
    struct Category: Decodable { let id, name: String }
    let user: User
    let period: Period
    let accounts: [Account]
    let categories: [Category]
    let transactions: [Entry]

    var active: [Account] { accounts.filter { !$0.isArchived } }
    var sorted: [Entry] { transactions.sorted { $0.postedAt > $1.postedAt } }
    func total(where include: (Int64) -> Bool = { _ in true }) -> Money {
        let sum = active.map(\.balance)
            .filter { $0.currency == period.currency && include($0.amountMinor) }
            .reduce(Int64(0)) { $0 + $1.amountMinor }
        return Money(amountMinor: sum, currency: period.currency)
    }

    func category(_ entry: Entry) -> String {
        categories.first { $0.id == entry.categoryId }?.name ?? "Uncategorized"
    }

    func account(_ entry: Entry) -> String {
        accounts.first { $0.id == entry.accountId }?.name ?? "Unknown account"
    }

    func filtered(_ query: String, accountID: String? = nil) -> [Entry] {
        sorted.filter { entry in
            (accountID == nil || entry.accountId == accountID) &&
            (query.isEmpty || [entry.payee, category(entry), account(entry), entry.notes ?? ""]
                .contains { $0.localizedCaseInsensitiveContains(query) })
        }
    }
}

enum ServiceError: LocalizedError {
    case login, expired, unavailable, challenge

    var errorDescription: String? {
        switch self {
        case .login: return "Check your email and password, then try again."
        case .challenge: return "Finish verifying your account on cashvoya.com before signing in."
        case .expired: return "Your session ended. Please sign in again."
        case .unavailable: return "Could not reach CashVoya. Check your connection and try again."
        }
    }
}

struct CashVoyaAPI {
    // Public identifiers from CashVoya's production config.json. Keep credentials on fixed HTTPS origins.
    private let client = "3oqcnihc1a86f77sfgcv8mmi67"
    private let session = URLSession(configuration: .ephemeral)
    private struct SignIn: Decodable {
        struct Tokens: Decodable { let IdToken: String }
        let AuthenticationResult: Tokens?
    }
    private struct Sync: Decodable { let dashboard: Snapshot }

    func signIn(email: String, password: String) async throws -> String {
        var request = URLRequest(url: URL(string: "https://cognito-idp.us-west-2.amazonaws.com/")!)
        request.httpMethod = "POST"
        request.setValue("application/x-amz-json-1.1", forHTTPHeaderField: "Content-Type")
        request.setValue("AWSCognitoIdentityProviderService.InitiateAuth", forHTTPHeaderField: "X-Amz-Target")
        request.httpBody = try JSONSerialization.data(withJSONObject: [
            "AuthFlow": "USER_PASSWORD_AUTH", "ClientId": client,
            "AuthParameters": ["USERNAME": email, "PASSWORD": password]
        ])
        let (data, response) = try await session.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode
        if status == 400 {
            if String(decoding: data, as: UTF8.self).contains("UserNotConfirmedException") {
                throw ServiceError.challenge
            }
            throw ServiceError.login
        }
        guard status == 200 else { throw ServiceError.unavailable }
        guard let token = try JSONDecoder().decode(SignIn.self, from: data).AuthenticationResult?.IdToken
        else { throw ServiceError.challenge }
        return token
    }

    func dashboard(token: String, sync: Bool) async throws -> Snapshot {
        let base = "https://yg254jw8h2.execute-api.us-west-2.amazonaws.com/api/"
        var request = URLRequest(url: URL(string: base + (sync ? "plaid/sync" : "dashboard"))!)
        request.httpMethod = sync ? "POST" : "GET"
        request.setValue("Bearer " + token, forHTTPHeaderField: "Authorization")
        request.cachePolicy = .reloadIgnoringLocalCacheData
        let (data, response) = try await session.data(for: request)
        switch (response as? HTTPURLResponse)?.statusCode {
        case 401, 403: throw ServiceError.expired
        case 200: break
        default: throw ServiceError.unavailable
        }
        if sync { return try JSONDecoder().decode(Sync.self, from: data).dashboard }
        return try JSONDecoder().decode(Snapshot.self, from: data)
    }
}

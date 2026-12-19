import Foundation

let data = try Data(contentsOf: URL(fileURLWithPath: "ios/FinAppMobile/Sample.json"))
let demo = try JSONDecoder().decode(Snapshot.self, from: data)
precondition(demo.total().amountMinor == 1349168)
precondition(demo.total { $0 < 0 }.amountMinor == -52847)
precondition(demo.filtered("GROC").first?.payee == "Market Square")
precondition(demo.filtered("", accountID: "a2").count == 3)
precondition(demo.filtered("missing").isEmpty)
precondition(demo.sorted.first?.dateLabel.contains("18") == true)
let mixed = try JSONDecoder().decode(Snapshot.self, from: Data("""
{"user":{"displayName":"Example"},"period":{"currency":"USD"},"accounts":[
{"id":"1","name":"One","type":"checking","balance":{"amountMinor":200,"currency":"EUR"},"isArchived":false},
{"id":"2","name":"Two","type":"credit","balance":{"amountMinor":-100,"currency":"USD"},"isArchived":true}
],"categories":[],"transactions":[]}
""".utf8))
precondition(mixed.total().amountMinor == 0)
print("CashVoya model checks passed")

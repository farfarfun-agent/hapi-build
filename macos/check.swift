import Foundation

// Run the same signed Catalyst executable in two successive processes.
@main
struct Check {
    static func main() throws {
        let store = MacLoginStore()
        let hub = "https://\(CommandLine.arguments[2]).invalid"
        let first = HubCredentials(hubUrl: hub, accessToken: "synthetic")
        let updated = HubCredentials(hubUrl: hub, accessToken: "updated", jwt: "cached")
        switch CommandLine.arguments[1] {
        case "write":
            let before = try store.credentials(forHub: hub)
            precondition(before == nil)
            try store.store(first)
            let read = try store.credentials(forHub: hub)
            precondition(read == first)
            try store.store(updated)
        case "read":
            let restored = try store.credentials(forHub: hub)
            precondition(restored == updated)
            try store.deleteCredentials(forHub: hub)
            try store.deleteCredentials(forHub: hub)
            let deleted = try store.credentials(forHub: hub)
            precondition(deleted == nil)
        default: fatalError("Invalid test step")
        }
    }
}

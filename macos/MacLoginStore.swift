
#if targetEnvironment(macCatalyst)
/// The native library only manages this app's generic passwords. Keep all
/// secrets in the user's keychain, including when a keychain operation fails.
public struct MacLoginStore: CredentialStoring {
    private typealias Access = @convention(c) (
        CFData, CFData?, UnsafeMutablePointer<Unmanaged<CFData>?>?
    ) -> OSStatus

    private static let access: Access? = {
        guard let url = Bundle.main.privateFrameworksURL?.appendingPathComponent("HapiLogin.dylib"),
              let handle = dlopen(url.path, RTLD_LOCAL | RTLD_NOW),
              let entry = dlsym(handle, "HapiLoginKeychain") else { return nil }
        return unsafeBitCast(entry, to: Access.self)
    }()

    public init() {}

    private func call(_ hub: String, value: Data? = nil,
                      output: UnsafeMutablePointer<Unmanaged<CFData>?>? = nil) throws {
        guard let access = Self.access else { throw KeychainError(status: errSecNotAvailable) }
        let status = access(Data(hub.utf8) as CFData, value as CFData?, output)
        if status == errSecSuccess || (status == errSecItemNotFound && value == nil) { return }
        throw KeychainError(status: status)
    }

    public func credentials(forHub hubUrl: String) throws -> HubCredentials? {
        var output: Unmanaged<CFData>?
        try call(hubUrl, output: &output)
        guard let data = output?.takeRetainedValue() else { return nil }
        return try JSONDecoder().decode(HubCredentials.self, from: data as Data)
    }

    public func store(_ credentials: HubCredentials) throws {
        try call(credentials.hubUrl, value: JSONEncoder().encode(credentials))
    }

    public func deleteCredentials(forHub hubUrl: String) throws {
        try call(hubUrl)
    }
}
#endif

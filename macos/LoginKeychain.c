// Native macOS login-keychain adapter for the community Catalyst app.
// Use the default user keychain with its standard access controls. The
// SecItem API in a Catalyst process always requires a provisioned access group.
#include <Security/Security.h>
#include <stdint.h>

static const char service[] = "com.farfarfun.agent.hapi.mac.hubs";

// read: output supplied, write: value supplied, delete: neither supplied.
// The returned CFData is retained for the caller.
OSStatus HapiLoginKeychain(CFDataRef account, CFDataRef value, CFDataRef *output) {
    if (!account || CFDataGetLength(account) == 0 || CFDataGetLength(account) > UINT32_MAX ||
        (value && (output || CFDataGetLength(value) > UINT32_MAX))) {
        return errSecParam;
    }
    if (output) *output = NULL;
    SecKeychainRef keychain = NULL;
    OSStatus status = SecKeychainCopyDefault(&keychain);
    if (status != errSecSuccess) return status;

    SecKeychainItemRef item = NULL;
    UInt32 length = 0;
    void *bytes = NULL;
    const UInt32 size = (UInt32)CFDataGetLength(account);
    const char *name = (const char *)CFDataGetBytePtr(account);
    status = SecKeychainFindGenericPassword(keychain, sizeof(service) - 1, service, size, name,
                                           output ? &length : NULL, output ? &bytes : NULL, &item);
    if (status == errSecSuccess) {
        if (output) {
            *output = CFDataCreate(NULL, bytes, length);
            if (!*output) status = errSecAllocate;
        } else if (value) {
            status = SecKeychainItemModifyAttributesAndData(item, NULL,
                (UInt32)CFDataGetLength(value), CFDataGetBytePtr(value));
        } else {
            status = SecKeychainItemDelete(item);
        }
    } else if (status == errSecItemNotFound && value) {
        status = SecKeychainAddGenericPassword(keychain, sizeof(service) - 1, service, size, name,
            (UInt32)CFDataGetLength(value), CFDataGetBytePtr(value), NULL);
    }
    if (bytes) SecKeychainItemFreeContent(NULL, bytes);
    if (item) CFRelease(item);
    CFRelease(keychain);
    return status;
}

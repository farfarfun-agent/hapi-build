"""Apply the community macOS credential store only to the Catalyst checkout."""
from pathlib import Path

ios = Path("upstream/ios")
store = ios / "Packages/HapiKit/Sources/HapiClient/Auth/KeychainStore.swift"
model = ios / "Hapi/Models/AppModel.swift"
project = ios / "Hapi.xcodeproj/project.pbxproj"

def replace(file, old, new, count):
    source = file.read_text()
    if source.count(old) != count:
        raise RuntimeError(f"Unexpected upstream change in {file}")
    file.write_text(source.replace(old, new))

replace(model, "credentialStore: any CredentialStoring = KeychainCredentialStore()",
        "credentialStore: any CredentialStoring = MacLoginStore()", 1)
replace(project, "PRODUCT_BUNDLE_IDENTIFIER = run.hapi.app",
        "PRODUCT_BUNDLE_IDENTIFIER = com.farfarfun.agent.hapi.mac", 4)
with store.open("a") as dest:
    dest.write(Path("macos/MacLoginStore.swift").read_text())

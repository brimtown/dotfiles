// Font helper for install.sh / doctor.sh.
//   swift fonts.swift check <PostScriptName>...   exit 1 if any name doesn't resolve
//   swift fonts.swift register <file.ttf>...      register fonts for the current user
// Why: on a fresh Mac, fonts that Homebrew casks copy into ~/Library/Fonts
// were not picked up by the font system, so iTerm silently fell back to Menlo.
import CoreText
import Foundation

let args = Array(CommandLine.arguments.dropFirst())
guard let mode = args.first else { exit(2) }
let rest = Array(args.dropFirst())

switch mode {
case "check":
    var missing = false
    for name in rest {
        let resolved = CTFontCopyPostScriptName(CTFontCreateWithName(name as CFString, 12, nil)) as String
        if resolved != name { print("missing font: \(name)"); missing = true }
    }
    exit(missing ? 1 : 0)
case "register":
    let urls = rest.map { URL(fileURLWithPath: $0) } as CFArray
    CTFontManagerRegisterFontURLs(urls, .user, true) { errors, done in
        for e in (errors as? [CFError] ?? []) {
            // "already registered" is fine
            if CFErrorGetCode(e) != CTFontManagerError.alreadyRegistered.rawValue { print("font error: \(e)") }
        }
        if done { exit(0) }
        return true
    }
    RunLoop.main.run()
default:
    exit(2)
}

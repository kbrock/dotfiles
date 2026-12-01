// Print apps WindowServer marks unresponsive (Activity Monitor's "Not Responding"), one "pid<TAB>name" per line.
// --all prints every app with its state, for checking the detector itself.
import AppKit

typealias MainConnectionID = @convention(c) () -> Int32
typealias IsAppUnresponsive = @convention(c) (Int32, UnsafePointer<ProcessSerialNumber>) -> Bool
typealias ProcessForPID = @convention(c) (pid_t, UnsafeMutablePointer<ProcessSerialNumber>) -> OSStatus

func symbol<T>(_ lib: String, _ name: String, _ type: T.Type) -> T {
    guard let handle = dlopen(lib, RTLD_NOW), let sym = dlsym(handle, name) else {
        FileHandle.standardError.write("missing \(name) in \(lib)\n".data(using: .utf8)!)
        exit(2)
    }
    return unsafeBitCast(sym, to: type)
}

let skyLight = "/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight"
let appServices = "/System/Library/Frameworks/ApplicationServices.framework/ApplicationServices"
let mainConnection = symbol(skyLight, "CGSMainConnectionID", MainConnectionID.self)
let isUnresponsive = symbol(skyLight, "CGSEventIsAppUnresponsive", IsAppUnresponsive.self)
let processForPID = symbol(appServices, "GetProcessForPID", ProcessForPID.self)

let showAll = CommandLine.arguments.contains("--all")
let cid = mainConnection()

for app in NSWorkspace.shared.runningApplications where app.activationPolicy != .prohibited {
    var psn = ProcessSerialNumber()
    guard processForPID(app.processIdentifier, &psn) == noErr else { continue }
    let hung = isUnresponsive(cid, &psn)
    let name = app.localizedName ?? app.bundleIdentifier ?? "?"
    if showAll {
        print("\(app.processIdentifier)\t\(name)\t\(hung ? "NOT RESPONDING" : "ok")")
    } else if hung {
        print("\(app.processIdentifier)\t\(name)")
    }
}

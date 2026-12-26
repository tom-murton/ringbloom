import Foundation

/// The release gate's switch. FORCE_PRODUCTION_PATHS is set only by
/// build-an-app/scripts/release-gate on its own test builds, never in project settings
/// and never in a build sent to Apple.
///
/// Where code runs only for a real App Store install, make the check answer yes:
///
///     #if FORCE_PRODUCTION_PATHS
///     return true
///     #else
///     ... the real check ...
///     #endif
///
/// and call `ProductionPaths.ran("name")` after that code has finished.
enum ProductionPaths {
    static var forced: Bool {
        #if FORCE_PRODUCTION_PATHS
        true
        #else
        false
        #endif
    }

    /// Reports that gated code ran to the end. Does nothing in a shipped build.
    static func ran(_ name: StaticString) {
        #if FORCE_PRODUCTION_PATHS
        let nonce = ProcessInfo.processInfo.environment["RELEASE_GATE_NONCE"] ?? "none"
        let line = "WEEVOLVE_FORCE_PRODUCTION_PATHS_DO_NOT_SHIP \(nonce) \(name)\n"
        NSLog("%@", line)
        lock.lock()
        defer { lock.unlock() }
        let folder = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent("release-gate.log")
        if let handle = try? FileHandle(forWritingTo: url) {
            defer { try? handle.close() }
            _ = try? handle.seekToEnd()
            try? handle.write(contentsOf: Data(line.utf8))
        } else {
            try? Data(line.utf8).write(to: url)
        }
        #endif
    }

    #if FORCE_PRODUCTION_PATHS
    private static let lock = NSLock()
    #endif
}

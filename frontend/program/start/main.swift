import AppKit

/// START HERE. Starts the app.
MainActor.assumeIsolated {
    // For measuring only, see docs/PERFORMANCE.md.
    if ProcessInfo.processInfo.environment["MONOLITH_MAIN_QOS"] == "default" {
        pthread_set_qos_class_self_np(QOS_CLASS_DEFAULT, 0)
    }
    // AppDelegate reads the command line; without this AppKit would open the same paths once more.
    // The other two keep macOS from starting a helper process, "AutoFill (Monolith)", for passwords in text
    // fields: Monolith has none. Its name depends on the version of macOS.
    UserDefaults.standard.register(defaults: ["NSTreatUnknownArgumentsAsOpen": "NO",
                                              "NSInitialToolTipDelay": 500, // milliseconds; macOS waits much longer
                                              "NSAutoFillHeuristicControllerEnabled": false, "NSAutoFillHeuristicsEnabled": false])

    // What is selected in a menu or a list is the system's blue, whatever colour the user has in macOS. AppKit reads
    // this from the app's own settings before the system's. 4 is blue.
    UserDefaults.standard.set(4, forKey: "AppleAccentColor")

    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.regular)
    withExtendedLifetime(delegate) { app.run() } // the app keeps no reference to its delegate
}

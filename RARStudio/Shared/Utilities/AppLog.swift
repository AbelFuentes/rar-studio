import OSLog

/// Centralized loggers. Keeps subsystem and categories consistent.
enum AppLog {
    private static let subsystem = "com.abelfuentes.rarstudio"

    static let app = Logger(subsystem: subsystem, category: "app")
    static let importFlow = Logger(subsystem: subsystem, category: "import")
    static let inspection = Logger(subsystem: subsystem, category: "inspection")
}

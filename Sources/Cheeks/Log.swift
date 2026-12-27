// Never log which apps are in the bar: counts and states only.
import os

enum Log {
    static let app = Logger(subsystem: "com.kuosuko.Cheeks", category: "app")
    static let bar = Logger(subsystem: "com.kuosuko.Cheeks", category: "bar")
    static let tidy = Logger(subsystem: "com.kuosuko.Cheeks", category: "tidy")
    static let nuisances = Logger(subsystem: "com.kuosuko.Cheeks", category: "nuisances")
}

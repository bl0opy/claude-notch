import Foundation

/// A line in the notch's log (~/Library/Logs/notch-shell.log under launchd), for
/// what it did that you can't see afterwards: where it put itself and why it
/// folded or hid.
enum Log {
    private static let stamp: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"
        return formatter
    }()

    static func line(_ text: String) {
        FileHandle.standardError.write(Data("\(stamp.string(from: Date())) \(text)\n".utf8))
    }
}

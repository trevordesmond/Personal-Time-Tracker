import Foundation

public enum PTTErrorCode: String, Codable, Sendable {
    case validation = "PTT-ERR-VALIDATION"
    case notFound = "PTT-ERR-NOT-FOUND"
    case conflict = "PTT-ERR-CONFLICT"
    case privacyEndpoint = "PTT-ERR-PRIVACY-ENDPOINT"
    case io = "PTT-ERR-IO"
}

public struct PTTError: Error, LocalizedError, Codable, Sendable, Equatable {
    public let code: PTTErrorCode
    public let message: String

    public init(code: PTTErrorCode, message: String) {
        self.code = code
        self.message = message
    }

    public var errorDescription: String? {
        "[\(code.rawValue)] \(message)"
    }

    public static func validation(_ message: String) -> PTTError {
        PTTError(code: .validation, message: message)
    }

    public static func notFound(_ message: String) -> PTTError {
        PTTError(code: .notFound, message: message)
    }

    public static func conflict(_ message: String) -> PTTError {
        PTTError(code: .conflict, message: message)
    }

    public static func privacyEndpoint(_ message: String) -> PTTError {
        PTTError(code: .privacyEndpoint, message: message)
    }

    public static func io(_ message: String) -> PTTError {
        PTTError(code: .io, message: message)
    }
}

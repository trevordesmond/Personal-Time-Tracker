import Foundation
import SQLite3

public enum SQLValue: Sendable, Equatable {
    case null
    case integer(Int64)
    case real(Double)
    case text(String)

    public var stringValue: String? {
        if case let .text(s) = self { return s }
        return nil
    }

    public var intValue: Int? {
        if case let .integer(i) = self { return Int(i) }
        return nil
    }

    public var boolValue: Bool {
        if case let .integer(i) = self { return i != 0 }
        return false
    }
}

private let SQLITE_TRANSIENT_DESTRUCTOR = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

public final class SQLiteDatabase: @unchecked Sendable {
    public let dbURL: URL
    private var handle: OpaquePointer?
    private let lock = NSRecursiveLock()

    public init(dbURL: URL) throws {
        self.dbURL = dbURL
        try FileManager.default.createDirectory(
            at: dbURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        var rawHandle: OpaquePointer?
        let flags = SQLITE_OPEN_CREATE | SQLITE_OPEN_READWRITE | SQLITE_OPEN_FULLMUTEX
        let rc = sqlite3_open_v2(dbURL.path, &rawHandle, flags, nil)
        guard rc == SQLITE_OK, let opened = rawHandle else {
            let msg = rawHandle.flatMap { String(cString: sqlite3_errmsg($0)) } ?? "sqlite3_open_v2 failed (\(rc))"
            if let rawHandle { sqlite3_close(rawHandle) }
            throw PTTError.io("Unable to open SQLite vault at '\(dbURL.path)': \(msg)")
        }
        self.handle = opened
        try executeScript("""
            PRAGMA journal_mode = WAL;
            PRAGMA synchronous = NORMAL;
            PRAGMA busy_timeout = 5000;
            PRAGMA foreign_keys = ON;
            """)
    }

    deinit {
        if let h = handle {
            sqlite3_close_v2(h)
        }
    }

    public func executeScript(_ sql: String) throws {
        lock.lock()
        defer { lock.unlock() }
        guard let db = handle else {
            throw PTTError.io("Database handle is closed.")
        }
        var errMsg: UnsafeMutablePointer<CChar>?
        let rc = sqlite3_exec(db, sql, nil, nil, &errMsg)
        if rc != SQLITE_OK {
            let message = errMsg.map { String(cString: $0) } ?? currentErrorMessage(db)
            if let errMsg { sqlite3_free(errMsg) }
            throw mapSQLiteError(code: rc, message: message)
        }
    }

    @discardableResult
    public func execute(_ sql: String, _ params: [SQLValue] = []) throws -> Int {
        lock.lock()
        defer { lock.unlock() }
        guard let db = handle else {
            throw PTTError.io("Database handle is closed.")
        }
        var stmt: OpaquePointer?
        let prepRC = sqlite3_prepare_v2(db, sql, -1, &stmt, nil)
        guard prepRC == SQLITE_OK, let statement = stmt else {
            throw mapSQLiteError(code: prepRC, message: currentErrorMessage(db))
        }
        defer { sqlite3_finalize(statement) }

        try bind(params, to: statement, db: db)
        let stepRC = sqlite3_step(statement)
        guard stepRC == SQLITE_DONE || stepRC == SQLITE_ROW else {
            throw mapSQLiteError(code: stepRC, message: currentErrorMessage(db))
        }
        return Int(sqlite3_changes(db))
    }

    public func query(_ sql: String, _ params: [SQLValue] = []) throws -> [[String: SQLValue]] {
        lock.lock()
        defer { lock.unlock() }
        guard let db = handle else {
            throw PTTError.io("Database handle is closed.")
        }
        var stmt: OpaquePointer?
        let prepRC = sqlite3_prepare_v2(db, sql, -1, &stmt, nil)
        guard prepRC == SQLITE_OK, let statement = stmt else {
            throw mapSQLiteError(code: prepRC, message: currentErrorMessage(db))
        }
        defer { sqlite3_finalize(statement) }

        try bind(params, to: statement, db: db)

        let colCount = sqlite3_column_count(statement)
        var colNames: [String] = []
        colNames.reserveCapacity(Int(colCount))
        for idx in 0..<colCount {
            if let cName = sqlite3_column_name(statement, idx) {
                colNames.append(String(cString: cName))
            } else {
                colNames.append("col_\(idx)")
            }
        }

        var rows: [[String: SQLValue]] = []
        while true {
            let stepRC = sqlite3_step(statement)
            if stepRC == SQLITE_ROW {
                var row: [String: SQLValue] = Dictionary(minimumCapacity: Int(colCount))
                for idx in 0..<colCount {
                    let colType = sqlite3_column_type(statement, idx)
                    let key = colNames[Int(idx)]
                    switch colType {
                    case SQLITE_INTEGER:
                        row[key] = .integer(sqlite3_column_int64(statement, idx))
                    case SQLITE_FLOAT:
                        row[key] = .real(sqlite3_column_double(statement, idx))
                    case SQLITE_TEXT:
                        if let cText = sqlite3_column_text(statement, idx) {
                            row[key] = .text(String(cString: cText))
                        } else {
                            row[key] = .null
                        }
                    default:
                        row[key] = .null
                    }
                }
                rows.append(row)
            } else if stepRC == SQLITE_DONE {
                break
            } else {
                throw mapSQLiteError(code: stepRC, message: currentErrorMessage(db))
            }
        }
        return rows
    }

    public func inTransaction<T>(_ block: () throws -> T) throws -> T {
        lock.lock()
        defer { lock.unlock() }
        let spName = "sp_\(UUID().uuidString.replacingOccurrences(of: "-", with: ""))"
        try execute("SAVEPOINT \(spName);")
        do {
            let value = try block()
            try execute("RELEASE SAVEPOINT \(spName);")
            return value
        } catch {
            _ = try? execute("ROLLBACK TO SAVEPOINT \(spName);")
            _ = try? execute("RELEASE SAVEPOINT \(spName);")
            throw error
        }
    }

    private func bind(_ params: [SQLValue], to statement: OpaquePointer, db: OpaquePointer) throws {
        for (offset, param) in params.enumerated() {
            let idx = Int32(offset + 1)
            let rc: Int32
            switch param {
            case .null:
                rc = sqlite3_bind_null(statement, idx)
            case let .integer(val):
                rc = sqlite3_bind_int64(statement, idx, val)
            case let .real(val):
                rc = sqlite3_bind_double(statement, idx, val)
            case let .text(str):
                rc = str.withCString { cStr in
                    sqlite3_bind_text(statement, idx, cStr, -1, SQLITE_TRANSIENT_DESTRUCTOR)
                }
            }
            if rc != SQLITE_OK {
                throw mapSQLiteError(code: rc, message: currentErrorMessage(db))
            }
        }
    }

    private func currentErrorMessage(_ db: OpaquePointer) -> String {
        if let cStr = sqlite3_errmsg(db) {
            return String(cString: cStr)
        }
        return "Unknown SQLite error"
    }

    private func mapSQLiteError(code: Int32, message: String) -> PTTError {
        let lower = message.lowercased()
        if lower.contains("unique constraint") {
            return PTTError.conflict("Unique constraint violation: \(message)")
        }
        if lower.contains("foreign key constraint") {
            return PTTError.notFound("Referenced entity does not exist: \(message)")
        }
        if lower.contains("check constraint") || lower.contains("not null constraint") || code == SQLITE_CONSTRAINT {
            return PTTError.validation("Database constraint validation failed: \(message)")
        }
        return PTTError.io("SQLite error (\(code)): \(message)")
    }
}

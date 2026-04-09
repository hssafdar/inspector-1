import Foundation

// MARK: - JSON Value

indirect enum JSONValue: Codable, Equatable, Sendable, CustomStringConvertible {
    case null
    case bool(Bool)
    case number(Double)
    case string(String)
    case array([JSONValue])
    case object([String: JSONValue])

    var description: String {
        switch self {
        case .null: return "null"
        case .bool(let b): return b ? "true" : "false"
        case .number(let n):
            if n == n.rounded() && abs(n) < 1e15 {
                return String(format: "%.0f", n)
            }
            return String(n)
        case .string(let s): return "\"\(s)\""
        case .array(let a): return "[\(a.map(\.description).joined(separator: ", "))]"
        case .object(let o):
            let pairs = o.sorted { $0.key < $1.key }.map { "\"\($0.key)\": \($0.value)" }
            return "{\(pairs.joined(separator: ", "))}"
        }
    }

    var prettyPrinted: String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(self),
              let string = String(data: data, encoding: .utf8) else {
            return description
        }
        return string
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let b = try? container.decode(Bool.self) {
            self = .bool(b)
        } else if let n = try? container.decode(Double.self) {
            self = .number(n)
        } else if let s = try? container.decode(String.self) {
            self = .string(s)
        } else if let a = try? container.decode([JSONValue].self) {
            self = .array(a)
        } else if let o = try? container.decode([String: JSONValue].self) {
            self = .object(o)
        } else {
            throw DecodingError.dataCorruptedError(
                in: container, debugDescription: "Cannot decode JSONValue")
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .null: try container.encodeNil()
        case .bool(let b): try container.encode(b)
        case .number(let n): try container.encode(n)
        case .string(let s): try container.encode(s)
        case .array(let a): try container.encode(a)
        case .object(let o): try container.encode(o)
        }
    }

    var objectValue: [String: JSONValue]? {
        if case .object(let o) = self { return o }
        return nil
    }

    var arrayValue: [JSONValue]? {
        if case .array(let a) = self { return a }
        return nil
    }

    var stringValue: String? {
        if case .string(let s) = self { return s }
        return nil
    }
}

// MARK: - JSON-RPC

struct JSONRPCRequest: Encodable {
    let jsonrpc = "2.0"
    let id: Int?
    let method: String
    let params: JSONValue?

    enum CodingKeys: String, CodingKey {
        case jsonrpc, id, method, params
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(jsonrpc, forKey: .jsonrpc)
        if let id { try container.encode(id, forKey: .id) }
        try container.encode(method, forKey: .method)
        if let params { try container.encode(params, forKey: .params) }
    }
}

struct JSONRPCResponse<T: Decodable>: Decodable {
    let jsonrpc: String
    let id: Int?
    let result: T?
    let error: JSONRPCErrorDetail?
}

struct JSONRPCErrorDetail: Decodable {
    let code: Int
    let message: String
}

// MARK: - MCP Protocol Types

struct MCPInitializeResult: Decodable {
    let protocolVersion: String?
    let capabilities: MCPServerCapabilities?
    let serverInfo: MCPServerInfo?
}

struct MCPServerCapabilities: Decodable {
    let tools: JSONValue?
    let resources: JSONValue?
    let prompts: JSONValue?
}

struct MCPServerInfo: Decodable {
    let name: String
    let version: String?
}

struct MCPTool: Decodable, Identifiable {
    let name: String
    let description: String?
    let inputSchema: JSONValue?

    var id: String { name }

    var parameters: [(name: String, type: String, required: Bool, description: String?)] {
        guard let schema = inputSchema?.objectValue,
              let properties = schema["properties"]?.objectValue else {
            return []
        }
        let requiredSet = Set(schema["required"]?.arrayValue?.compactMap(\.stringValue) ?? [])
        return properties.sorted { $0.key < $1.key }.map { key, value in
            let type = value.objectValue?["type"]?.stringValue ?? "any"
            let desc = value.objectValue?["description"]?.stringValue
            return (name: key, type: type, required: requiredSet.contains(key), description: desc)
        }
    }
}

struct MCPToolsListResult: Decodable {
    let tools: [MCPTool]?
}

struct MCPContentItem: Decodable {
    let type: String
    let text: String?
}

struct MCPToolCallResult: Decodable {
    let content: [MCPContentItem]?
    let isError: Bool?
}

struct MCPResource: Decodable, Identifiable {
    let uri: String
    let name: String?
    let description: String?
    let mimeType: String?

    var id: String { uri }
}

struct MCPResourcesListResult: Decodable {
    let resources: [MCPResource]?
}

struct MCPPrompt: Decodable, Identifiable {
    let name: String
    let description: String?

    var id: String { name }
}

struct MCPPromptsListResult: Decodable {
    let prompts: [MCPPrompt]?
}

// MARK: - Errors

enum MCPError: LocalizedError {
    case invalidURL
    case invalidResponse
    case httpError(Int, String)
    case rpcError(Int, String)
    case noResult
    case notConnected

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid server URL"
        case .invalidResponse: return "Invalid response from server"
        case .httpError(let code, let msg): return "HTTP \(code): \(msg)"
        case .rpcError(let code, let msg): return "RPC Error \(code): \(msg)"
        case .noResult: return "No result in response"
        case .notConnected: return "Not connected to server"
        }
    }
}

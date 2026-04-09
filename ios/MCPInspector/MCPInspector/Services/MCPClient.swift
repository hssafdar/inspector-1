import Foundation

actor MCPClient {
    let serverURL: URL
    let customHeaders: [String: String]
    private var sessionId: String?
    private var requestId: Int = 0

    init(serverURL: URL, customHeaders: [String: String] = [:]) {
        self.serverURL = serverURL
        self.customHeaders = customHeaders
    }

    private func nextId() -> Int {
        requestId += 1
        return requestId
    }

    private func makeRequest(method: String, params: JSONValue? = nil, notification: Bool = false) throws -> URLRequest {
        var req = URLRequest(url: serverURL)
        req.httpMethod = "POST"
        req.timeoutInterval = 60
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("application/json, text/event-stream", forHTTPHeaderField: "Accept")

        if let sid = sessionId {
            req.setValue(sid, forHTTPHeaderField: "Mcp-Session-Id")
        }

        for (k, v) in customHeaders {
            req.setValue(v, forHTTPHeaderField: k)
        }

        let body = JSONRPCRequest(
            id: notification ? nil : nextId(),
            method: method,
            params: params
        )
        req.httpBody = try JSONEncoder().encode(body)
        return req
    }

    func sendRequest<T: Decodable>(method: String, params: JSONValue? = nil) async throws -> T {
        let req = try makeRequest(method: method, params: params)
        let (data, response) = try await URLSession.shared.data(for: req)

        guard let http = response as? HTTPURLResponse else {
            throw MCPError.invalidResponse
        }

        if let sid = http.value(forHTTPHeaderField: "Mcp-Session-Id") {
            sessionId = sid
        }

        guard http.statusCode == 200 else {
            let body = String(data: data, encoding: .utf8) ?? ""
            throw MCPError.httpError(http.statusCode, body)
        }

        let ct = http.value(forHTTPHeaderField: "Content-Type") ?? ""

        if ct.contains("text/event-stream") {
            return try parseSSE(data)
        }

        let rpc = try JSONDecoder().decode(JSONRPCResponse<T>.self, from: data)
        if let err = rpc.error {
            throw MCPError.rpcError(err.code, err.message)
        }
        guard let result = rpc.result else {
            throw MCPError.noResult
        }
        return result
    }

    func sendNotification(method: String, params: JSONValue? = nil) async throws {
        let req = try makeRequest(method: method, params: params, notification: true)
        let (_, response) = try await URLSession.shared.data(for: req)

        guard let http = response as? HTTPURLResponse else {
            throw MCPError.invalidResponse
        }

        if let sid = http.value(forHTTPHeaderField: "Mcp-Session-Id") {
            sessionId = sid
        }

        guard (200...299).contains(http.statusCode) else {
            throw MCPError.httpError(http.statusCode, "Notification failed")
        }
    }

    private func parseSSE<T: Decodable>(_ data: Data) throws -> T {
        guard let text = String(data: data, encoding: .utf8) else {
            throw MCPError.invalidResponse
        }

        for line in text.components(separatedBy: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard trimmed.hasPrefix("data:") else { continue }
            let json = String(trimmed.dropFirst(5)).trimmingCharacters(in: .whitespaces)
            guard !json.isEmpty, json != "[DONE]" else { continue }

            let jsonData = Data(json.utf8)
            let rpc = try JSONDecoder().decode(JSONRPCResponse<T>.self, from: jsonData)
            if let err = rpc.error {
                throw MCPError.rpcError(err.code, err.message)
            }
            if let result = rpc.result {
                return result
            }
        }
        throw MCPError.noResult
    }

    // MARK: - MCP Operations

    func initialize() async throws -> MCPInitializeResult {
        let params = JSONValue.object([
            "protocolVersion": .string("2025-03-26"),
            "capabilities": .object([:]),
            "clientInfo": .object([
                "name": .string("MCPInspector-iOS"),
                "version": .string("1.0.0"),
            ]),
        ])
        let result: MCPInitializeResult = try await sendRequest(method: "initialize", params: params)
        try await sendNotification(method: "notifications/initialized")
        return result
    }

    func listTools() async throws -> [MCPTool] {
        let result: MCPToolsListResult = try await sendRequest(method: "tools/list")
        return result.tools ?? []
    }

    func callTool(name: String, arguments: [String: JSONValue]) async throws -> MCPToolCallResult {
        let params = JSONValue.object([
            "name": .string(name),
            "arguments": .object(arguments),
        ])
        return try await sendRequest(method: "tools/call", params: params)
    }

    func listResources() async throws -> MCPResourcesListResult {
        return try await sendRequest(method: "resources/list")
    }

    func listPrompts() async throws -> MCPPromptsListResult {
        return try await sendRequest(method: "prompts/list")
    }
}

import Foundation
import Observation

struct MCPServerConfig: Codable, Equatable {
    let name: String
    let url: String
    let headers: [String: String]
    var enabled: Bool
}

enum ConnectionStatus: String {
    case disconnected = "Disconnected"
    case connecting = "Connecting..."
    case connected = "Connected"
    case error = "Error"
}

@MainActor
@Observable
class MCPServerModel: Identifiable {
    let id = UUID()
    let config: MCPServerConfig
    var status: ConnectionStatus = .disconnected
    var serverInfo: MCPServerInfo?
    var capabilities: MCPServerCapabilities?
    var tools: [MCPTool] = []
    var resources: [MCPResource] = []
    var prompts: [MCPPrompt] = []
    var errorMessage: String?
    private var client: MCPClient?

    init(config: MCPServerConfig) {
        self.config = config
    }

    func connect() async {
        guard status != .connecting else { return }
        if status == .connected { disconnect() }

        status = .connecting
        errorMessage = nil

        do {
            guard let url = URL(string: config.url) else {
                throw MCPError.invalidURL
            }
            let newClient = MCPClient(serverURL: url, customHeaders: config.headers)
            let result = try await newClient.initialize()

            self.client = newClient
            self.serverInfo = result.serverInfo
            self.capabilities = result.capabilities
            self.status = .connected

            if result.capabilities?.tools != nil {
                self.tools = try await newClient.listTools()
            }
            if result.capabilities?.resources != nil {
                let res = try await newClient.listResources()
                self.resources = res.resources ?? []
            }
            if result.capabilities?.prompts != nil {
                let pr = try await newClient.listPrompts()
                self.prompts = pr.prompts ?? []
            }
        } catch {
            self.errorMessage = error.localizedDescription
            self.status = .error
            self.client = nil
        }
    }

    func disconnect() {
        client = nil
        status = .disconnected
        tools = []
        resources = []
        prompts = []
        serverInfo = nil
        capabilities = nil
        errorMessage = nil
    }

    func callTool(name: String, arguments: [String: JSONValue]) async throws -> MCPToolCallResult {
        guard let client else { throw MCPError.notConnected }
        return try await client.callTool(name: name, arguments: arguments)
    }

    func refreshTools() async {
        guard let client else { return }
        do {
            self.tools = try await client.listTools()
        } catch {
            // Silently fail on refresh
        }
    }
}

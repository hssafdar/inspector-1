import Foundation

enum DefaultServers {
    static let all: [MCPServerConfig] = [
        MCPServerConfig(
            name: "canvas-lms-mcp",
            url: "https://mcp.illinihunt.org/mcp",
            headers: [
                "CANVAS_API_TOKEN":
                    "21066~89x3MNwZT7CWTNfuFZeNLEPHKrVL2697xa2xnvGVPZaP6wZAQzUF3YUVUcD67hWB",
                "CANVAS_BASE_URL": "https://canvas.odu.edu",
            ],
            enabled: true
        ),
        MCPServerConfig(
            name: "pdfspark",
            url: "https://pdfspark.dev/mcp",
            headers: [:],
            enabled: true
        ),
        MCPServerConfig(
            name: "DeepWiki",
            url: "https://mcp.deepwiki.com/mcp",
            headers: [:],
            enabled: true
        ),
    ]
}

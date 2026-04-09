import SwiftUI

struct ToolsListView: View {
    let servers: [MCPServerModel]
    @State private var searchText = ""

    private struct ToolItem: Identifiable {
        let id: String
        let server: MCPServerModel
        let tool: MCPTool
    }

    private var allTools: [ToolItem] {
        servers.filter { $0.status == .connected }.flatMap { server in
            server.tools.map {
                ToolItem(id: "\(server.id):\($0.name)", server: server, tool: $0)
            }
        }
    }

    private var filteredTools: [ToolItem] {
        if searchText.isEmpty { return allTools }
        return allTools.filter {
            $0.tool.name.localizedCaseInsensitiveContains(searchText)
                || ($0.tool.description?.localizedCaseInsensitiveContains(searchText) ?? false)
        }
    }

    var body: some View {
        List(filteredTools) { item in
            NavigationLink(destination: ToolExecutionView(server: item.server, tool: item.tool)) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(item.tool.name)
                            .font(.subheadline.monospaced())
                        Spacer()
                        Text(item.server.config.name)
                            .font(.caption2)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.fill.tertiary)
                            .clipShape(Capsule())
                    }
                    if let desc = item.tool.description {
                        Text(desc)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                }
            }
        }
        .searchable(text: $searchText, prompt: "Search tools")
        .navigationTitle("All Tools")
        .overlay {
            if allTools.isEmpty {
                ContentUnavailableView(
                    "No Tools",
                    systemImage: "wrench.and.screwdriver",
                    description: Text("Connect to a server to see its tools")
                )
            }
        }
    }
}

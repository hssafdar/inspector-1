import SwiftUI

struct ContentView: View {
    @State private var servers: [MCPServerModel] = DefaultServers.all.map { MCPServerModel(config: $0) }
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                ServerListView(servers: servers)
                    .navigationTitle("MCP Servers")
            }
            .tabItem {
                Label("Servers", systemImage: "server.rack")
            }
            .tag(0)

            NavigationStack {
                ToolsListView(servers: servers)
            }
            .tabItem {
                Label("Tools", systemImage: "wrench.and.screwdriver")
            }
            .tag(1)
        }
    }
}

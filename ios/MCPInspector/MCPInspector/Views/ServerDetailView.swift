import SwiftUI

struct ServerDetailView: View {
    var server: MCPServerModel

    var body: some View {
        List {
            Section("Connection") {
                HStack {
                    Text("Status")
                    Spacer()
                    StatusBadge(status: server.status)
                }

                if let error = server.errorMessage {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                }

                Button(server.status == .connected ? "Disconnect" : "Connect") {
                    Task {
                        if server.status == .connected {
                            server.disconnect()
                        } else {
                            await server.connect()
                        }
                    }
                }
                .disabled(server.status == .connecting)
            }

            if let info = server.serverInfo {
                Section("Server Info") {
                    LabeledContent("Name", value: info.name)
                    if let version = info.version {
                        LabeledContent("Version", value: version)
                    }
                }
            }

            if !server.config.headers.isEmpty {
                Section("Custom Headers") {
                    ForEach(
                        server.config.headers.sorted(by: { $0.key < $1.key }), id: \.key
                    ) { key, value in
                        VStack(alignment: .leading) {
                            Text(key)
                                .font(.caption.bold())
                            Text(value)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                }
            }

            if server.status == .connected {
                if !server.tools.isEmpty {
                    Section("Tools (\(server.tools.count))") {
                        ForEach(server.tools) { tool in
                            NavigationLink(
                                destination: ToolExecutionView(server: server, tool: tool)
                            ) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(tool.name)
                                        .font(.subheadline.monospaced())
                                    if let desc = tool.description {
                                        Text(desc)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(2)
                                    }
                                }
                            }
                        }
                    }
                }

                if !server.resources.isEmpty {
                    Section("Resources (\(server.resources.count))") {
                        ForEach(server.resources) { resource in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(resource.name ?? resource.uri)
                                    .font(.subheadline.monospaced())
                                if let desc = resource.description {
                                    Text(desc)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }

                if !server.prompts.isEmpty {
                    Section("Prompts (\(server.prompts.count))") {
                        ForEach(server.prompts) { prompt in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(prompt.name)
                                    .font(.subheadline.monospaced())
                                if let desc = prompt.description {
                                    Text(desc)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(server.config.name)
        .navigationBarTitleDisplayMode(.inline)
        .refreshable {
            if server.status == .connected {
                await server.refreshTools()
            }
        }
    }
}

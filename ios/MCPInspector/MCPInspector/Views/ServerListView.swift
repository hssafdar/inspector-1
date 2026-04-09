import SwiftUI

struct ServerListView: View {
    let servers: [MCPServerModel]

    var body: some View {
        List(servers) { server in
            NavigationLink(value: server.id) {
                ServerRow(server: server)
            }
        }
        .navigationDestination(for: UUID.self) { id in
            if let server = servers.first(where: { $0.id == id }) {
                ServerDetailView(server: server)
            }
        }
    }
}

struct ServerRow: View {
    var server: MCPServerModel

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(server.config.name)
                    .font(.headline)
                Text(server.config.url)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            StatusBadge(status: server.status)
        }
        .padding(.vertical, 4)
    }
}

struct StatusBadge: View {
    let status: ConnectionStatus

    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(statusColor)
                .frame(width: 8, height: 8)
            Text(status.rawValue)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var statusColor: Color {
        switch status {
        case .disconnected: return .gray
        case .connecting: return .orange
        case .connected: return .green
        case .error: return .red
        }
    }
}

import SwiftUI

struct ToolExecutionView: View {
    let server: MCPServerModel
    let tool: MCPTool

    @State private var paramValues: [String: String] = [:]
    @State private var result: MCPToolCallResult?
    @State private var isExecuting = false
    @State private var errorText: String?

    var body: some View {
        Form {
            Section("Tool") {
                LabeledContent("Name", value: tool.name)
                if let desc = tool.description {
                    Text(desc)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            if !tool.parameters.isEmpty {
                Section("Parameters") {
                    ForEach(tool.parameters, id: \.name) { param in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(param.name)
                                    .font(.subheadline.bold())
                                Text(param.type)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                if param.required {
                                    Text("required")
                                        .font(.caption2)
                                        .foregroundStyle(.red)
                                }
                            }
                            if let desc = param.description {
                                Text(desc)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            TextField(param.name, text: binding(for: param.name))
                                .textFieldStyle(.roundedBorder)
                                .font(.body.monospaced())
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.never)
                        }
                    }
                }
            }

            Section {
                Button(action: execute) {
                    HStack {
                        if isExecuting {
                            ProgressView()
                                .scaleEffect(0.8)
                        }
                        Text(isExecuting ? "Executing..." : "Execute Tool")
                    }
                    .frame(maxWidth: .infinity)
                }
                .disabled(isExecuting || server.status != .connected)
            }

            if let error = errorText {
                Section("Error") {
                    Text(error)
                        .font(.caption.monospaced())
                        .foregroundStyle(.red)
                }
            }

            if let result {
                Section("Result") {
                    if let isErr = result.isError, isErr {
                        Label("Error", systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.red)
                    }
                    ForEach(
                        Array((result.content ?? []).enumerated()), id: \.offset
                    ) { _, item in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.type.uppercased())
                                .font(.caption2.bold())
                                .foregroundStyle(.secondary)
                            if let text = item.text {
                                ScrollView(.horizontal) {
                                    Text(text)
                                        .font(.caption.monospaced())
                                        .textSelection(.enabled)
                                }
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(tool.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func binding(for param: String) -> Binding<String> {
        Binding(
            get: { paramValues[param, default: ""] },
            set: { paramValues[param] = $0 }
        )
    }

    private func execute() {
        isExecuting = true
        errorText = nil
        result = nil

        Task {
            do {
                var args: [String: JSONValue] = [:]
                for (key, value) in paramValues where !value.isEmpty {
                    if let data = value.data(using: .utf8),
                        let json = try? JSONDecoder().decode(JSONValue.self, from: data)
                    {
                        args[key] = json
                    } else {
                        args[key] = .string(value)
                    }
                }
                result = try await server.callTool(name: tool.name, arguments: args)
            } catch {
                errorText = error.localizedDescription
            }
            isExecuting = false
        }
    }
}

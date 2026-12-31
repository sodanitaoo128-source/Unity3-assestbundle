import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @State private var importing = false
    @State private var jobs: [ConversionJob] = []

    var body: some View {
        NavigationView {
            List {
                Section {
                    Button {
                        importing = true
                    } label: {
                        Label("Import .unity3d / .ab", systemImage: "square.and.arrow.down")
                    }
                }
                Section("Jobs") {
                    if jobs.isEmpty {
                        Text("No conversions yet").foregroundStyle(.secondary)
                    }
                    ForEach(jobs) { job in
                        JobRow(job: job)
                    }
                }
            }
            .navigationTitle("AEON")
            .fileImporter(
                isPresented: $importing,
                allowedContentTypes: [.data],
                allowsMultipleSelection: true
            ) { result in
                switch result {
                case .success(let urls): enqueue(urls)
                case .failure(let e): print("import error:", e)
                }
            }
        }
    }

    private func enqueue(_ urls: [URL]) {
        for url in urls {
            let job = ConversionJob(sourceURL: url)
            jobs.insert(job, at: 0)
            run(job)
        }
    }

    private func run(_ job: ConversionJob) {
        guard let idx = jobs.firstIndex(where: { $0.id == job.id }) else { return }
        jobs[idx].status = .running
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                let out = try Converter.convert(source: job.sourceURL) { p in
                    DispatchQueue.main.async { jobs[idx].progress = p }
                }
                DispatchQueue.main.async {
                    jobs[idx].status = .done
                    jobs[idx].outputURL = out
                }
            } catch {
                DispatchQueue.main.async {
                    jobs[idx].status = .failed
                    jobs[idx].error = error.localizedDescription
                }
            }
        }
    }
}

struct JobRow: View {
    let job: ConversionJob
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(job.sourceURL.lastPathComponent).font(.headline)
            switch job.status {
            case .pending:
                Text("Pending").foregroundStyle(.secondary)
            case .running:
                ProgressView(value: job.progress)
            case .done:
                Text("✓ Converted — \(job.outputURL?.lastPathComponent ?? "")")
                    .foregroundStyle(.green)
            case .failed:
                Text("✗ \(job.error ?? "error")").foregroundStyle(.red)
            }
        }
        .padding(.vertical, 4)
    }
}

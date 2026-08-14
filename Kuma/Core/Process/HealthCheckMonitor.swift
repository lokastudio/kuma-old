import Foundation

@MainActor
final class HealthCheckMonitor {
    let serviceID: UUID
    let urlString: String
    let intervalSeconds: Int
    
    private var monitorTask: Task<Void, Never>?
    private var onStatusChange: ((ServiceState, String) -> Void)?
    
    init(serviceID: UUID, urlString: String, intervalSeconds: Int = 5, onStatusChange: ((ServiceState, String) -> Void)? = nil) {
        self.serviceID = serviceID
        self.urlString = urlString
        self.intervalSeconds = max(1, intervalSeconds)
        self.onStatusChange = onStatusChange
    }
    
    deinit {
        monitorTask?.cancel()
    }
    
    func start() {
        stop()
        
        var normalizedUrlString = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        if !normalizedUrlString.hasPrefix("http://") && !normalizedUrlString.hasPrefix("https://") {
            normalizedUrlString = "http://" + normalizedUrlString
        }
        
        guard let url = URL(string: normalizedUrlString), url.scheme != nil else {
            onStatusChange?(.error, "Invalid URL string: \(urlString)")
            return
        }
        
        let initialJitterMs = Int.random(in: 0...1200)
        monitorTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(initialJitterMs))
            while !Task.isCancelled {
                await self?.performCheck(url: url)
                
                try? await Task.sleep(for: .seconds(self?.intervalSeconds ?? 5))
            }
        }
    }
    
    func stop() {
        monitorTask?.cancel()
        monitorTask = nil
    }
    
    private func performCheck(url: URL) async {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 4.0
        request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        request.setValue("Kuma/3.0 (macOS HealthCheck)", forHTTPHeaderField: "User-Agent")
        
        let dateStr = Date.now.formatted(date: .omitted, time: .standard)
        
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse {
                if (200...399).contains(httpResponse.statusCode) {
                    onStatusChange?(.running, "[\(dateStr)] GET \(url.absoluteString) -> \(httpResponse.statusCode) OK")
                } else {
                    onStatusChange?(.error, "[\(dateStr)] GET \(url.absoluteString) -> HTTP \(httpResponse.statusCode)")
                }
            } else {
                onStatusChange?(.error, "[\(dateStr)] GET \(url.absoluteString) -> Invalid response")
            }
        } catch {
            onStatusChange?(.error, "[\(dateStr)] GET \(url.absoluteString) -> Failed: \(error.localizedDescription)")
        }
    }
}

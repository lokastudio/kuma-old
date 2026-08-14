import Foundation

/// Fast, zero-subprocess C Darwin socket client for inspecting Docker/Podman engines over Unix Domain Sockets.
struct UnixSocketClient: Sendable {
    /// Standard socket paths on macOS
    static let defaultDockerSockets = [
        "/var/run/docker.sock",
        ("~/.docker/run/docker.sock" as NSString).expandingTildeInPath,
        ("~/.docker/desktop/docker.sock" as NSString).expandingTildeInPath
    ]
    
    static let defaultPodmanSockets = [
        ("/var/run/podman/podman.sock" as NSString).expandingTildeInPath,
        ("~/.local/share/containers/podman/machine/podman.sock" as NSString).expandingTildeInPath,
        ("~/.local/share/containers/podman/machine/qemu/podman.sock" as NSString).expandingTildeInPath
    ]
    
    /// Finds the first accessible Unix domain socket for a given provider type.
    static func availableSocketPath(for type: ProviderType) -> String? {
        let candidates = (type == .podman) ? defaultPodmanSockets : defaultDockerSockets
        let fm = FileManager.default
        return candidates.first { fm.fileExists(atPath: $0) }
    }
    
    /// Performs a zero-fork HTTP GET request over a Unix Domain Socket.
    static func get(socketPath: String, requestPath: String) async -> Data? {
        let expandedPath = (socketPath as NSString).expandingTildeInPath
        guard FileManager.default.fileExists(atPath: expandedPath) else { return nil }
        
        return await Task.detached(priority: .userInitiated) {
            let fd = socket(AF_UNIX, SOCK_STREAM, 0)
            guard fd >= 0 else { return nil }
            defer { close(fd) }
            
            var addr = sockaddr_un()
            addr.sun_family = sa_family_t(AF_UNIX)
            
            let pathBytes = expandedPath.utf8CString
            guard pathBytes.count <= MemoryLayout.size(ofValue: addr.sun_path) else { return nil }
            
            withUnsafeMutablePointer(to: &addr.sun_path) { ptr in
                let rawPtr = UnsafeMutableRawPointer(ptr)
                pathBytes.withUnsafeBufferPointer { buf in
                    rawPtr.copyMemory(from: buf.baseAddress!, byteCount: buf.count)
                }
            }
            
            let addrLen = socklen_t(MemoryLayout<sa_family_t>.size + pathBytes.count)
            let connectResult = withUnsafePointer(to: &addr) {
                $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                    connect(fd, $0, addrLen)
                }
            }
            
            guard connectResult == 0 else { return nil }
            
            let httpRequest = "GET \(requestPath) HTTP/1.0\r\nHost: localhost\r\n\r\n"
            let bytesWritten = httpRequest.withCString { write(fd, $0, strlen($0)) }
            guard bytesWritten > 0 else { return nil }
            
            var responseData = Data()
            var buffer = [UInt8](repeating: 0, count: 4096)
            
            while true {
                let bytesRead = read(fd, &buffer, buffer.count)
                if bytesRead > 0 {
                    responseData.append(buffer, count: bytesRead)
                } else {
                    break
                }
            }
            
            return responseData
        }.value
    }
}

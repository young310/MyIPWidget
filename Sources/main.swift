import Cocoa
import SwiftUI

// MARK: - IP Monitor

class IPMonitor: ObservableObject {
    @Published var localIP: String = "..."
    @Published var publicIP: String = "..."
    @Published var interface: String = "..."
    @Published var updatedAt: String = "--:--:--"
    @Published var isRefreshing: Bool = false

    private var timer: Timer?

    init() {
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            self?.refresh()
        }
    }

    func refresh() {
        localIP = getLocalIP()
        interface = getInterface()
        updatedAt = currentTime()
        fetchPublicIP()
    }

    /// Manual refresh triggered by tapping the panel. Shows a spinning
    /// indicator and stops it when the public IP request completes (or
    /// after a 5s safety net when there is no network).
    func manualRefresh() {
        isRefreshing = true
        refresh()
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in
            self?.isRefreshing = false
        }
    }

    private func getLocalIP() -> String {
        let candidates = ["en0", "en1", "utun0"]
        for iface in candidates {
            if let ip = ipForInterface(iface) { return ip }
        }
        return "N/A"
    }

    private func getInterface() -> String {
        let task = Process()
        task.launchPath = "/bin/sh"
        task.arguments = ["-c", "route get default 2>/dev/null | grep interface | awk '{print $2}'"]
        let pipe = Pipe()
        task.standardOutput = pipe
        try? task.run()
        task.waitUntilExit()
        let output = String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return output.isEmpty ? "en0" : output
    }

    private func ipForInterface(_ name: String) -> String? {
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let first = ifaddr else { return nil }
        defer { freeifaddrs(first) }
        var ptr = first
        while true {
            let flags = Int32(ptr.pointee.ifa_flags)
            let family = ptr.pointee.ifa_addr.pointee.sa_family
            let ifname = String(cString: ptr.pointee.ifa_name)
            if ifname == name, family == UInt8(AF_INET), flags & IFF_UP != 0 {
                var addr = ptr.pointee.ifa_addr.pointee
                var hostname = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                getnameinfo(&addr, socklen_t(ptr.pointee.ifa_addr.pointee.sa_len),
                            &hostname, socklen_t(NI_MAXHOST), nil, 0, NI_NUMERICHOST)
                return String(cString: hostname)
            }
            guard let next = ptr.pointee.ifa_next else { break }
            ptr = next
        }
        return nil
    }

    private func fetchPublicIP() {
        guard let url = URL(string: "https://api.ipify.org") else { return }
        URLSession.shared.dataTask(with: url) { [weak self] data, _, _ in
            let ip = data.flatMap { String(data: $0, encoding: .utf8) }?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? "N/A"
            DispatchQueue.main.async {
                self?.publicIP = ip
                self?.isRefreshing = false
            }
        }.resume()
    }

    private func currentTime() -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f.string(from: Date())
    }
}

// MARK: - IP Label with copy feedback

struct IPLabel: View {
    let ip: String
    let isCopied: Bool

    var body: some View {
        HStack(spacing: 4) {
            Text(isCopied ? "Copied!" : ip)
                .font(.system(size: 15, weight: .semibold, design: .monospaced))
                .foregroundColor(isCopied ? .green : .white)
            if isCopied {
                Image(systemName: "checkmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.green)
            }
        }
        .onHover { hovering in
            hovering ? NSCursor.pointingHand.push() : NSCursor.pop()
        }
    }
}

// MARK: - Refresh indicator

struct SpinningArrow: View {
    @State private var rotation: Double = 0

    var body: some View {
        Image(systemName: "arrow.clockwise")
            .font(.system(size: 8, weight: .semibold))
            .rotationEffect(.degrees(rotation))
            .animation(
                Animation.linear(duration: 0.8).repeatForever(autoreverses: false),
                value: rotation
            )
            .onAppear { rotation = 360 }
    }
}

// MARK: - SwiftUI View

struct IPWidgetView: View {
    @ObservedObject var monitor: IPMonitor
    @State private var isHovered = false
    @State private var copiedIP: String? = nil

    private func copy(_ ip: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(ip, forType: .string)
        withAnimation(.easeInOut(duration: 0.15)) { copiedIP = ip }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            withAnimation(.easeInOut(duration: 0.15)) { copiedIP = nil }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("NETWORK INFO")
                    .font(.system(size: 8, weight: .medium, design: .monospaced))
                    .foregroundColor(.white.opacity(0.4))
                    .kerning(2)
                Spacer()
                if monitor.isRefreshing {
                    SpinningArrow()
                        .foregroundColor(.white.opacity(0.5))
                } else {
                    Image(systemName: "arrow.up.and.down.and.arrow.left.and.right")
                        .font(.system(size: 8))
                        .foregroundColor(.white.opacity(isHovered ? 0.4 : 0))
                }
            }
            .padding(.bottom, 4)

            HStack(spacing: 8) {
                Text("Local ")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(.white.opacity(0.45))
                    .frame(width: 40, alignment: .leading)
                IPLabel(ip: monitor.localIP, isCopied: copiedIP == monitor.localIP)
                    .onTapGesture { copy(monitor.localIP) }
            }

            HStack(spacing: 8) {
                Text("Public")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(.white.opacity(0.45))
                    .frame(width: 40, alignment: .leading)
                IPLabel(ip: monitor.publicIP, isCopied: copiedIP == monitor.publicIP)
                    .onTapGesture { copy(monitor.publicIP) }
            }

            Text("\(monitor.interface) · \(monitor.updatedAt)")
                .font(.system(size: 9, design: .monospaced))
                .foregroundColor(.white.opacity(0.3))
                .padding(.top, 4)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(red: 0.06, green: 0.06, blue: 0.1).opacity(isHovered ? 0.95 : 0.88))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.white.opacity(isHovered ? 0.2 : 0.1), lineWidth: 1)
                )
        )
        .shadow(color: .black.opacity(0.4), radius: 8, x: 0, y: 2)
        .onTapGesture { monitor.manualRefresh() }
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) { isHovered = hovering }
            if hovering {
                NSCursor.openHand.push()
            } else {
                NSCursor.pop()
            }
        }
    }
}

// MARK: - Window Delegate (saves position after drag)

class WidgetWindowDelegate: NSObject, NSWindowDelegate {
    func windowDidMove(_ notification: Notification) {
        guard let win = notification.object as? NSWindow else { return }
        let origin = win.frame.origin
        UserDefaults.standard.set([origin.x, origin.y], forKey: "widgetOrigin")
    }
}

// MARK: - App Entry Point

let monitor = IPMonitor()
let app = NSApplication.shared
app.setActivationPolicy(.accessory)

let winWidth: CGFloat = 280
let winHeight: CGFloat = 115

let window = NSWindow(
    contentRect: NSRect(x: 0, y: 0, width: winWidth, height: winHeight),
    styleMask: [.borderless, .nonactivatingPanel],
    backing: .buffered,
    defer: false
)
window.level = .floating
window.backgroundColor = .clear
window.isOpaque = false
window.hasShadow = false
window.ignoresMouseEvents = false
window.isMovableByWindowBackground = true
window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]

let delegate = WidgetWindowDelegate()
window.delegate = delegate

let hostingView = NSHostingView(rootView: IPWidgetView(monitor: monitor))
hostingView.frame = window.contentView!.bounds
hostingView.autoresizingMask = [.width, .height]
window.contentView = hostingView

if let saved = UserDefaults.standard.array(forKey: "widgetOrigin") as? [Double] {
    window.setFrameOrigin(NSPoint(x: saved[0], y: saved[1]))
} else if let screen = NSScreen.main {
    window.setFrameOrigin(NSPoint(
        x: screen.frame.width - winWidth - 20,
        y: screen.frame.height - winHeight - 50
    ))
}

window.orderFrontRegardless()
app.run()

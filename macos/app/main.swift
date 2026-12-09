import SwiftUI

let flag = "/Users/Shared/tiktok-vpn-split.on"

func sh(_ cmd: String) -> String {
    let p = Process(); p.executableURL = URL(fileURLWithPath: "/bin/zsh"); p.arguments = ["-c", cmd]
    let out = Pipe(); p.standardOutput = out; p.standardError = Pipe()
    try? p.run(); p.waitUntilExit()
    return String(data: out.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
}

final class Model: ObservableObject {
    @Published var switchOn = FileManager.default.fileExists(atPath: flag)
    @Published var serviceInstalled = true
    @Published var vpnConnected = false
    @Published var splitActive = false
    @Published var normalIP = "…"
    @Published var vpnIP = "…"
    @Published var busy = false

    func setSwitch(_ on: Bool) {
        if on { _ = sh("touch \(flag); chmod 666 \(flag)") } else { _ = sh("rm -f \(flag)") }
        switchOn = on; refresh()
    }
    func refresh() {
        DispatchQueue.global().async {
            let svc = sh("launchctl print system/com.mubashir.tiktokvpnsplit >/dev/null 2>&1 && echo yes || echo no") == "yes"
            let conn = sh("scutil --nc list | grep com.free.vpn.hotspot.secure.vpnify | grep -q '(Connected)' && echo yes || echo no") == "yes"
            let act = sh("ps -axo args | grep 'tiktok-vpnify-split.json' | grep -v grep | wc -l | tr -d ' '") != "0"
            let on = FileManager.default.fileExists(atPath: flag)
            let normal = sh("curl -s --max-time 6 https://ipinfo.io/country")
            var vpn = "—"
            if conn {
                let ifc = sh("netstat -rn -f inet | awk '$1==\"default\" && $2 ~ /^link#/ && $4 ~ /^utun/ {print $4; exit}'")
                if !ifc.isEmpty { vpn = sh("curl -s --max-time 6 --interface \(ifc) https://ipinfo.io/country") }
            }
            DispatchQueue.main.async {
                self.serviceInstalled = svc; self.vpnConnected = conn; self.splitActive = act; self.switchOn = on
                self.normalIP = normal.isEmpty ? "?" : normal; self.vpnIP = vpn.isEmpty ? "?" : vpn
            }
        }
    }
    func restartLive() {
        busy = true
        DispatchQueue.global().async {
            _ = sh("osascript -e 'quit app \"TikTok LIVE Studio\"'; sleep 3; pkill -x 'TikTok LIVE Studio'; sleep 1; open -a 'TikTok LIVE Studio'")
            DispatchQueue.main.async { self.busy = false }
        }
    }
}

struct Row: View {
    let title: String; let value: String; let ok: Bool?
    var body: some View {
        HStack {
            Text(title)
            Spacer()
            Text(value).fontWeight(.semibold)
            if let ok = ok { Circle().fill(ok ? Color.green : Color.gray).frame(width: 10, height: 10) }
        }
    }
}

struct ContentView: View {
    @StateObject var m = Model()
    let timer = Timer.publish(every: 4, on: .main, in: .common).autoconnect()
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("TikTok VPN Split").font(.title2).bold()
            Text("VPNIFY ki location sirf TikTok LIVE Studio par lagti hai. Baqi Mac normal rehta hai.")
                .font(.callout).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
            Toggle(isOn: Binding(get: { m.switchOn }, set: { m.setSwitch($0) })) {
                Text("Split ON").font(.headline)
            }.toggleStyle(.switch).disabled(!m.serviceInstalled)
            Divider()
            Row(title: "Service installed", value: m.serviceInstalled ? "Haan" : "Nahi", ok: m.serviceInstalled)
            Row(title: "VPNIFY", value: m.vpnConnected ? "Connected" : "Band", ok: m.vpnConnected)
            Row(title: "TikTok LIVE Studio VPN par", value: m.splitActive ? "Haan" : "Nahi", ok: m.splitActive)
            Divider()
            Row(title: "Baqi Mac (Chrome etc.) ka mulk", value: m.normalIP, ok: nil)
            Row(title: "LIVE Studio ka mulk (VPN)", value: m.vpnIP, ok: nil)
            HStack {
                Button(m.busy ? "Restart ho raha hai…" : "TikTok LIVE Studio restart karo") { m.restartLive() }.disabled(m.busy)
                Spacer()
                Button("Refresh") { m.refresh() }
            }
            Text("VPNIFY on karne ke baad LIVE Studio ko restart karein.").font(.footnote).foregroundColor(.secondary)
        }
        .padding(20).frame(width: 420)
        .onAppear { m.refresh() }
        .onReceive(timer) { _ in m.refresh() }
    }
}

@main struct TikTokVPNSplitApp: App {
    var body: some Scene { WindowGroup { ContentView() }.windowResizability(.contentSize) }
}

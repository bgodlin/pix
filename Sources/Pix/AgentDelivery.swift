import Foundation
import AmbientCore

/// Keeps launch-time Agent reports in order until application wiring is ready.
/// A second app instance forwards the original links and never delivers them locally.
@MainActor
final class AgentDelivery {
    private let forward: ([URL]) -> Bool
    private var pending: [Event] = []
    private var send: ((Event) -> Void)?

    init(forward: @escaping ([URL]) -> Bool) { self.forward = forward }

    func receive(_ urls: [URL]) {
        guard !forward(urls) else { return }
        for url in urls {
            guard let event = Self.event(for: url) else { continue }
            if let send { send(event) } else { pending.append(event) }
        }
    }

    /// An Agent's report, or one of the fixed pix:// commands; nil for anything else.
    private static func event(for url: URL) -> Event? {
        if let report = AgentReport(url: url) { return .agent(report.state, agent: report.agent) }
        switch PixLink(url: url) {
        case .pet: return .pixPetted
        case .startFocus: return .startFocus
        case .stopFocus: return .stopFocus
        case .hide: return .hidePix
        case .show: return .showPix
        case nil: return nil
        }
    }

    func start(_ send: @escaping (Event) -> Void) {
        guard self.send == nil else { return }
        self.send = send
        let waiting = pending
        pending = []
        waiting.forEach(send)
    }
}

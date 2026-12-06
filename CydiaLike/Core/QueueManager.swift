import Foundation

enum QueueAction: Hashable {
    case install(Package)
    case remove(Package)
    case upgrade(Package)

    var package: Package {
        switch self {
        case .install(let p), .remove(let p), .upgrade(let p): return p
        }
    }

    var label: String {
        switch self {
        case .install: return "Install"
        case .remove: return "Remove"
        case .upgrade: return "Upgrade"
        }
    }
}

protocol QueueManagerDelegate: AnyObject {
    func queueDidChange(_ queue: [QueueAction])
}

/// Holds the set of actions the user has queued up (like Cydia/Sileo's
/// "Changes" tab) before they tap Confirm.
final class QueueManager {
    static let shared = QueueManager()
    private init() {}

    weak var delegate: QueueManagerDelegate?
    private(set) var actions: [QueueAction] = []

    func add(_ action: QueueAction) {
        actions.removeAll { $0.package.identifier == action.package.identifier }
        actions.append(action)
        delegate?.queueDidChange(actions)
    }

    func remove(forIdentifier identifier: String) {
        actions.removeAll { $0.package.identifier == identifier }
        delegate?.queueDidChange(actions)
    }

    func clear() {
        actions.removeAll()
        delegate?.queueDidChange(actions)
    }

    /// Executes every queued action in order, reporting progress lines back
    /// through `onLog`, and calls `completion` when the whole batch is done.
    func commit(onLog: @escaping (String) -> Void, completion: @escaping (Bool) -> Void) {
        let toInstallOrUpgrade = actions.compactMap { action -> String? in
            switch action {
            case .install(let p), .upgrade(let p): return p.identifier
            default: return nil
            }
        }
        let toRemove = actions.compactMap { action -> String? in
            if case .remove(let p) = action { return p.identifier }
            return nil
        }

        DispatchQueue.global(qos: .userInitiated).async {
            var ok = true

            if !toRemove.isEmpty {
                onLog("Removing \(toRemove.joined(separator: ", "))…")
                let result = AptWrapper.shared.remove(identifiers: toRemove)
                onLog(result.output)
                ok = ok && result.exitCode == 0
            }

            if !toInstallOrUpgrade.isEmpty {
                onLog("Installing/upgrading \(toInstallOrUpgrade.joined(separator: ", "))…")
                let result = AptWrapper.shared.install(identifiers: toInstallOrUpgrade)
                onLog(result.output)
                ok = ok && result.exitCode == 0
            }

            DispatchQueue.main.async {
                if ok { self.clear() }
                completion(ok)
            }
        }
    }
}

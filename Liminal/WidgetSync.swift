import Foundation
import WidgetKit

// MARK: - What the widgets show

extension AppStore {
    /// The widgets' data, from what the app has now. Meters that already started over show 0.
    var widgetData: WidgetData {
        let now = Date()
        let sessionLive = (self.usage.sessionResetAt ?? .distantPast) > now
        let weekLive = self.usage.weekResetAt > now
        let session = sessionLive ? min(100, (self.usage.sessionUSD ?? 0) / sessionLimit * 100) : 0
        let week = weekLive ? min(100, (self.usage.weekUSD ?? 0) / weekLimit * 100) : 0
        let chats = visibleChats.prefix(6).map { chat in
            WidgetData.ChatLine(id: chat.id, title: chat.title, updated: chat.updated,
                                colorHex: chat.projectID.flatMap { project($0)?.colorHex })
        }
        return WidgetData(
            name: self.prefs.name, plan: planLabel,
            sessionPercent: session, weekPercent: week,
            sessionResetAt: sessionLive && session > 0 ? self.usage.sessionResetAt : nil,
            weekResetAt: self.usage.weekResetAt,
            weekImages: weekLive ? (self.usage.weekImages ?? 0) : 0,
            rateEur: self.pay.rateEur, rateUsd: self.pay.rateUsd, rateDate: self.pay.rateDate,
            chats: Array(chats))
    }

    /// Shares the widgets' data when something they show changed, and asks them to redraw.
    /// `now` is for when the app goes to the background: it redraws right away.
    func publishWidgets(now: Bool = false) {
        let data = widgetData
        guard data != WidgetSync.last else { return }
        WidgetSync.last = data
        guard data.save() else { return }
        WidgetSync.reload(now: now)
    }
}

@MainActor
enum WidgetSync {
    static var last: WidgetData?
    private static var pending: Task<Void, Never>?

    /// At most one redraw every few seconds: while an answer is written the usage changes many times.
    static func reload(now: Bool) {
        if now {
            pending?.cancel()
            pending = nil
            WidgetCenter.shared.reloadAllTimelines()
            return
        }
        guard pending == nil else { return }
        pending = Task { @MainActor in
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled else { return }
            WidgetCenter.shared.reloadAllTimelines()
            pending = nil
        }
    }
}

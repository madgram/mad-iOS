import Foundation

public func madHidesPaid(_ toggle: MadSubToggle) -> Bool {
    let settings = InterfaceTuningSettingsStore.shared.cached
    return settings.on(settings.hidePaidStuff, toggle)
}

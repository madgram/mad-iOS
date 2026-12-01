import Foundation

public enum MadCoreFlags {
    private static func interfaceValue(_ key: String) -> Bool {
        guard let data = UserDefaults.standard.data(forKey: "interfaceTuningSettings.v1"), let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else {
            return false
        }
        return object[key] as? Bool ?? false
    }

    private static func interfaceInt(_ key: String) -> Int32? {
        guard let data = UserDefaults.standard.data(forKey: "interfaceTuningSettings.v1"), let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else {
            return nil
        }
        return (object[key] as? NSNumber)?.int32Value
    }

    public static var translationEngine: Int32 {
        if let value = interfaceInt("translationEngine") {
            return value
        }
        return freeTranslation ? 1 : 0
    }

    public static var translationFallback: Int32 {
        return interfaceInt("translationFallback") ?? 1
    }

    public static var rememberDeletedNames: Bool {
        if let value = interfaceIntRaw("rememberDeletedNames") as? Bool {
            return value
        }
        return true
    }

    public static var rememberPeerChanges: Bool {
        return interfaceValue("rememberPeerChanges")
    }

    public static var notifyKicked: Bool {
        if let value = interfaceIntRaw("notifyKicked") as? Bool {
            return value
        }
        return true
    }

    public static var notifyDeletions: Bool {
        return interfaceValue("notifyDeletedEdited") && subToggle("notifyDeletions")
    }

    public static var notifyEdits: Bool {
        return interfaceValue("notifyDeletedEdited") && subToggle("notifyEdits")
    }

    private static func interfaceIntRaw(_ key: String) -> Any? {
        guard let data = UserDefaults.standard.data(forKey: "interfaceTuningSettings.v1"), let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else {
            return nil
        }
        return object[key]
    }

    private static func subToggle(_ key: String) -> Bool {
        guard let subs = interfaceIntRaw("subToggles") as? [String: Any] else {
            return true
        }
        return subs[key] as? Bool ?? true
    }

    public static var sendInlineWithoutVia: Bool {
        return interfaceValue("sendInlineWithoutVia")
    }

    public static var freeTranslation: Bool {
        return interfaceValue("freeTranslation")
    }

    public static var pinsFromMutedChats: Bool {
        return interfaceValue("pinsFromMutedChats")
    }
}

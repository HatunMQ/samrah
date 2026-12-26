import Observation

@Observable
class TrackerViewModel {
    var players = ["نورة", "فهد", "أبو علي", "سارة", "بدر", "ريم", "ليان"]
    var gang = ["نورة"]   // تجريبي: نورة بس من العصابة
    var selected: String?

    var isGang: Bool { gang.contains(selected ?? "") }
    var resultText: String {
        "\(selected ?? "") من \(isGang ? "العصابة" : "أهل الحارة")"
    }
    var resultSound: String { isGang ? "tracker_right" : "tracker_wrong" }
}

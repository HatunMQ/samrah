import Foundation

enum HowToPlayStep: String, CaseIterable, Identifiable {

    case introduction
    case roles
    case round
    case winning
    case privacy
    case privacyTest

    var id: String {
        rawValue
    }

    // MARK: - Screen Titles

    var title: String {

        switch self {

        case .introduction:
            return "كيف نلعب؟"

        case .roles:
            return "مين في الحارة؟"

        case .round:
            return "من الليل للصباح"

        case .winning:
            return "متى نفوز؟"

        case .privacy:
            return "رسالة من فهد"

        case .privacyTest:
            return "اختبار الخصوصية"
        }
    }

    // MARK: - Screen Description

    var description: String {

        switch self {

        case .introduction:

            return """
            هدف أهل الحارة كشف العصابة.

            فهد يعلّمكم أدواركم ويعلن عن النتائج.
            خلّ جوالك قريب منك واكتم عن دورك.
            """

        case .winning:

            return """
            أهل الحارة يفوزون إذا كشفوا كل أفراد العصابة.

            والعصابة تفوز إذا سيطرت على الحارة.
            """

        case .privacy:

            return """
            إذا اهتز جوالك، اسمع رسالتك لحالك وانتبه لا تقول دورك ولا تعلّق على اختيارات الليل.
            """

        case .privacyTest:

            return """
            بيسمعك التطبيق «حيّاك في سمرة».

            إذا أحد غيرك سمعها، اشبك سماعاتك وجرّب مرة ثانية.
            """

        case .roles, .round:

            return ""
        }
    }

    // MARK: - Information Cards

    var items: [String] {

        switch self {

        case .roles:

            return [

                "العصابة تتفق على إخراج لاعب كل ليلة.",

                "حارس الحارة يحمي لاعب أو يحمي نفسه، وما يقدر يحمي نفس الشخص ليلتين ورا بعض.",

                "قصّاص الأثر يفحص لاعب ويعرف إذا كان من العصابة أو من أهل الحارة.",

                "أهل الحارة يتناقشون ويصوّتون لكشف العصابة."
            ]

        case .round:

            return [

                "بالليل اسمع نداء فهد وانتظر إشارتك.",

                "العصابة تختار خلال ٣٠ ثانية.",

                "الحارس يحمي والقصّاص يفحص.",

                "بالصباح نسمع النتيجة ونتناقش دقيقتين.",

                "التصويت خلال ٢٠ ثانية، وإذا تعادلوا نعيد التصويت مرة وحدة."
            ]

        default:

            return []
        }
    }

    // MARK: - Primary Button

    var primaryButtonTitle: String {

        switch self {

        case .introduction:
            return "تعرّف على الأدوار"

        case .roles:
            return "ترتيب الجولة"

        case .round:
            return "متى نفوز؟"

        case .winning:
            return "فهمت، نرجع"

        case .privacy:
            return "اختبر الصوت"

        case .privacyTest:
            return "الصوت خاص، كمّل"
        }
    }

    // MARK: - Secondary Button

    var secondaryButtonTitle: String {

        switch self {

        case .introduction:
            return "خصوصية الصوت"

        case .roles:
            return "رجوع"

        case .round:
            return "الأدوار"

        case .winning:
            return "ترتيب الجولة"

        case .privacy:
            return "رجوع"

        case .privacyTest:
            return "أعد الاختبار"
        }
    }
}

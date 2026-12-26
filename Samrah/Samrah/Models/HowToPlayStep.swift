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

    // MARK: - Current Step

    // The guide has four numbered pages. The privacy pages have no number.
    static let pageCount = 4

    var pageNumber: Int? {

        switch self {

        case .introduction:
            return 1

        case .roles:
            return 2

        case .round:
            return 3

        case .winning:
            return 4

        case .privacy, .privacyTest:
            return nil
        }
    }

    // MARK: - Artwork

    // The picture's name in Assets
    var imageName: String {

        switch self {

        case .introduction:
            return "home_door"

        case .roles:
            return "header_towers"

        case .round:
            return "night_moon"

        case .winning:
            return "trophy"

        case .privacy, .privacyTest:
            return "private_phone"
        }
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
            return "فهمت، يلا نلعب!"

        case .privacy:
            return "اختبر الصوت"

        case .privacyTest:
            return "الصوت خاص، كمّل"
        }
    }

    // MARK: - Secondary Button

    // Only two pages have a second button
    var secondaryButtonTitle: String? {

        switch self {

        case .introduction:
            return "خصوصية الصوت"

        case .privacyTest:
            return "أعد الاختبار"

        default:
            return nil
        }
    }

    // MARK: - Back Accessibility

    var backAccessibilityHint: String {

        switch self {

        case .introduction:
            return "العودة إلى الصفحة الرئيسية"

        case .roles:
            return "العودة إلى مقدمة اللعبة"

        case .round:
            return "العودة إلى الأدوار"

        case .winning:
            return "العودة إلى ترتيب الجولة"

        case .privacy:
            return "العودة إلى تعليمات اللعبة"

        case .privacyTest:
            return "العودة إلى رسالة فهد"
        }
    }
}

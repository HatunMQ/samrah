import Foundation

// The order the blind player hears the guide in:
// introduction → roles → round → phone → privacy → privacyTest → winning
enum HowToPlayStep: String, CaseIterable, Identifiable {

    case introduction
    case roles
    case round
    case phone          // كيف تلعب بجوالك؟ (الاهتزاز، صوت فهد، الاختيار بالـ VoiceOver)
    case privacy
    case privacyTest
    case winning

    var id: String {
        rawValue
    }

    // MARK: - Current Step

    // Six numbered pages. The privacy test shares the privacy page's number.
    static let pageCount = 6

    var pageNumber: Int? {

        switch self {

        case .introduction:
            return 1

        case .roles:
            return 2

        case .round:
            return 3

        case .phone:
            return 4

        case .privacy, .privacyTest:
            return 5

        case .winning:
            return 6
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

        case .phone, .privacy, .privacyTest:
            return "private_phone"

        case .winning:
            return "trophy"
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

        case .phone:
            return "كيف تلعب بجوالك؟"

        case .privacy:
            return "رسالة من فهد"

        case .privacyTest:
            return "اختبار الخصوصية"

        case .winning:
            return "متى نفوز؟"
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
            return "كيف تلعب بجوالك؟"

        case .phone:
            return "خصوصية الصوت"

        case .privacy:
            return "اختبر الصوت"

        case .privacyTest:
            return "الصوت خاص، كمّل"

        case .winning:
            return "فهمت، يلا نلعب!"
        }
    }

    /// VoiceOver: what happens after pressing the main button
    var primaryAccessibilityHint: String {

        switch self {

        case .introduction:
            return "ينقلك لصفحة الأدوار"

        case .roles:
            return "ينقلك لترتيب الجولة"

        case .round:
            return "ينقلك لشرح كيف تلعب بجوالك"

        case .phone:
            return "ينقلك لخصوصية الصوت"

        case .privacy:
            return "بيشتغل صوت تجربة، ارفع جوالك لأذنك أو البس سماعتك"

        case .privacyTest:
            return "ينقلك لشرح متى نفوز"

        case .winning:
            return "يقفل الشرح ويرجعك للصفحة الرئيسية"
        }
    }

    // MARK: - Secondary Button

    // Only the privacy test has a second button
    var secondaryButtonTitle: String? {

        switch self {

        case .privacyTest:
            return "أعد الاختبار"

        default:
            return nil
        }
    }

    var secondaryAccessibilityHint: String {
        "يعيد تشغيل صوت التجربة"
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

        case .phone:
            return "العودة إلى ترتيب الجولة"

        case .privacy:
            return "العودة إلى كيف تلعب بجوالك"

        case .privacyTest:
            return "العودة إلى رسالة فهد"

        case .winning:
            return "العودة إلى خصوصية الصوت"
        }
    }
}

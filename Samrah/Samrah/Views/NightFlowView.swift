import SwiftUI

struct NightFlowView: View {
    enum Role { case guardian, tracker, other }
    enum Step { case guardCall, guardPick, protected, tracker }

    var myRole = Role.guardian
    @State var step = Step.guardCall
    @State var round = 1
    @State var lastProtected: String?

    var body: some View {
        switch step {
        case .guardCall:
            RoleCallView(round: round)
                .task {
                    guard await wait(6) else { return }
                    if myRole == .guardian {
                        step = .guardPick
                    } else {
                        // للتجربة: كأن الحارس خلص
                        guard await wait(15) else { return }
                        step = .tracker
                    }
                }
        case .guardPick:
            GuardPickView(lastProtected: lastProtected,
                          onConfirm: { name in
                              lastProtected = name
                              step = .protected
                          })
                .task {
                    guard await wait(45) else { return }
                    lastProtected = nil
                    step = .tracker
                }
        case .protected:
            VStack(spacing: 24) {
                Text("تمت الحماية").font(.title.bold())
                Button("إخفاء الاختيار") { step = .tracker }
                    .buttonStyle(.glassProminent)
                    .controlSize(.large)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(red: 17/255, green: 16/255, blue: 39/255))
            .environment(\.colorScheme, .dark)
        case .tracker:
            TrackerFlowView(isTracker: myRole == .tracker,
                            round: round,
                            onFinished: {
                                round += 1
                                step = .guardCall
                            })
        }
    }

    func wait(_ seconds: Int) async -> Bool {
        (try? await Task.sleep(for: .seconds(seconds))) != nil
    }
}

#Preview("أنا الحارس") { NightFlowView(myRole: .guardian) }
#Preview("أنا القصاص") { NightFlowView(myRole: .tracker) }
#Preview("لاعب عادي") { NightFlowView(myRole: .other) }

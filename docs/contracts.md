# Implementation contracts
Root owns this file. Match APIs exactly; message root before changes.
## Layout
Shared/Core Swift sources compile directly in both app and extension: do NOT import NowMindfulCore in App/ or Widgets/. They also compile as Swift Package module NowMindfulCore for macOS unit tests. Shared/Resources JSON bundles in both. Shared/Activity excluded from package and compiled in native targets.
Name此刻正念; internalNowMindful; bundle com.local.cikemindfulness; extension .widgets; scheme cikemindfulness; iOS17+.
## Core API — core agent
public enum PracticeFamily: String,Codable,CaseIterable,Sendable,Identifiable { hands,feet,sound,sight,breath,emotion }; id:String; title:String (双手/脚下/声音/目光/呼吸/心绪); symbol:String; invitation:String.
public struct PracticeStep: Codable,Hashable,Sendable { text:String; durationSeconds:Int }
public struct Practice: Codable,Hashable,Identifiable,Sendable { id:String; family:PracticeFamily; title:String; subtitle:String; invitation:String; durationSeconds:Int; steps:[PracticeStep]; purpose:String; context:String; sourceIDs:[String]; evidenceNote:String; closing:String }
public struct SourceReference: Codable,Hashable,Identifiable,Sendable { id:String; kind:String (book/research/guidance); title:String; author:String; year:String; url:String; summary:String; limitation:String }
public struct PracticeCatalog: Sendable:
- practices:[Practice], sources:[SourceReference]
- static func load(bundle:Bundle = .main) throws -> PracticeCatalog (Bundle.module under SWIFT_PACKAGE as needed)
- init(practicesData:Data,sourcesData:Data) throws
- func practice(id:String)->Practice?
- func practices(in family:PracticeFamily)->[Practice]
- func sources(for practice:Practice)->[SourceReference]
- func suggested(at date:Date,calendar:Calendar = .current)->Practice
- static var fallback:PracticeCatalog (one usable neutral practice on load failure, no fatalError)
JSON roots ARRAY.
public struct PracticeMoment: Sendable { date:Date; practiceID:String }
public enum PracticeSchedule { static func moments(from date:Date,days:Int = 3,catalog:PracticeCatalog,calendar:Calendar = .current)->[PracticeMoment] }
First entry covers current period; further entries chronological at civil-calendar00/06/12/18 boundaries; handle DST.
public enum AppRoute: Equatable,Sendable { practice(String),companion,widgetGuide }; init?(url:URL); var url:URL.
Routes cikemindfulness://practice/<id>, cikemindfulness://companion, cikemindfulness://widget-guide. Reject wrong scheme, extra paths, malformed/unknown action.
public struct PracticeRecord: Codable,Identifiable,Hashable,Sendable { id:UUID; practiceID:String; date:Date; durationSeconds:Int; completed:Bool }
public enum AppAppearance:String,Codable,CaseIterable,Sendable { system,light,dark }
public struct UserPreferences:Codable,Sendable mutable fields hasCompletedOnboarding:Bool=false,hapticsEnabled:Bool=false,appearance:AppAppearance=.system,favoriteIDs:Set<String>=[]
@MainActor public final class LocalStore:
init(defaults:UserDefaults = .standard)
var preferences:UserPreferences {get set}
var records:[PracticeRecord] {get}
func append(_ record:PracticeRecord) (last100)
func clearHistory()
func reset()
Namespaced keys; recover corrupt data; never clear unrelated defaults.
Expose public initializers for models so UI can create records and tests/fixtures construct them.
## Activity API — extension agent
struct MindfulnessAttributes:ActivityAttributes with nested ContentState:Codable,Hashable {invitation:String;practiceID:String}; immutable sessionID:UUID,startedAt:Date,endsAt:Date.
@MainActor @Observable final class CompanionService:
init()
observable isActive:Bool,endsAt:Date?,errorMessage:String?,isSupported:Bool
func refresh() async
func start(practice:Practice) async
func end() async
Eight hours, pushType:nil, no alerts, at mostone; recover existing; clean expired foreground. No AppGroups/APNs needed. CompanionService source App/Services; attributes Shared/Activity. Widget views render native compact/minimal/expanded and lock-screen, no endless animation.
## UI API — UI agent
@MainActor @Observable final class AppModel { init(catalog:PracticeCatalog,store:LocalStore,companion:CompanionService); func handle(url:URL); func becameActive() async }
Own tabs/presentation/prefs/history; RootView:View {init(model:AppModel)}.
Do NOT create @main (root owns). UI dirs App/UI,App/State only. Root handles --ui-testing isolated defaults and --skip-onboarding. Provide accessibilityIdentifiers.
Onboarding can finish without widget placement or signing.
Screens此刻 (suggestion,companion,widget guide,recent);练习(family/favorites filters,18items);设置(appearance,haptics,evidence,privacy,history reset,widget guide).
Practice immersive native sheet/fullscreen with geometric animation, steps advance with actual active practice time. Pause on inactive/background; manual resume. Easy pause/resume/end/close/evidence. Completed=true only after full timed steps; early end completed=false with elapsed or omit zero-time. Natural breath, no imposed pace.
## Content API — content agent
JSON matching fields above; exactly3/family=18,20–60seconds; sum step durations equals total.3–4steps, concise original Chinese, invitation<=16characters, stable ASCII IDs e.g.hands-contact. Every sourceID exists. Sources distinguish book practice inspiration vs research, no quotes/fakepages or medical promises. No forced breath/holds/closed eyes. Author meaningful purpose,evidenceNote,closing. Provide scripts/validate_content.py stdlib.
## Coordination
No agent commits while tasks run concurrently. Root integrates/reviews/commits. Agent writes a short report under docs/reports/<task>.md; don't overwrite another agent's files. Tests may initially wait for content/core; note unavailable validation honestly and continue independent work.

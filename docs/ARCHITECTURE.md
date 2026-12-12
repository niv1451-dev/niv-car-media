# ארכיטקטורה

## עקרונות
1. **רוב הלוגיקה מחוץ ל-UI.** כל הכללים נמצאים במודול Swift טהור (`NivCarMediaCore`): השירותים, סדר הפתיחה, בטיחות, מועדפים, סידור ושמירת הגדרות. המודול נבנה ונבדק ב-macOS, ב-iOS, ב-Linux וב-Windows.
2. **שכבת האפליקציה דקה.** SwiftUI מציג את המסכים. UIKit ו-Core Motion משמשים רק לארבעה מתאמים: פתיחת URL, דפדפן פנימי, רטט וזיהוי תנועה. כל מתאם ממומש מול פרוטוקול שמוגדר בליבה, ולכן אפשר להחליף אותו בבדיקות.
3. **בלי תלויות חיצוניות.** רק Foundation, Observation, SwiftUI, UIKit, SafariServices ו-Core Motion. זה אומר טעינה מהירה, אפס סיכוני supply chain ואפס איסוף מידע.
4. **בלי רשת בזמן טעינה.** המסך נבנה מנתונים מקומיים מהפריים הראשון.

## מבנה התיקיות
```
niv-car-media/
├─ project.yml                  # הגדרת פרויקט Xcode (XcodeGen)
├─ Config/App.xcconfig          # הגדרות build. החתימה האישית בקובץ local שלא נשמר ב-git
├─ Packages/NivCarMediaCore/    # מודול הליבה, ללא UI
│  ├─ Sources/NivCarMediaCore/
│  │  ├─ Domain/                # ServiceID, MediaService, ServiceCatalog (6 השירותים)
│  │  ├─ Launch/                # LaunchPlanner, LaunchExecutor, SafetyPolicy, DrivingDetection
│  │  ├─ Preferences/           # UserPreferences (JSON עם גרסה), PreferencesStore
│  │  ├─ Presentation/          # HomeState (לוגיקה טהורה), HomeViewModel (@Observable)
│  │  └─ Support/               # RGBAColor
│  └─ Tests/NivCarMediaCoreTests/   # 97 בדיקות (Swift Testing)
├─ App/                         # אפליקציית iOS (SwiftUI)
│  ├─ Application/              # @main ו-composition root
│  ├─ Features/Home|Arrange|Settings/
│  ├─ DesignSystem/             # Theme (צבעים זהים לאתר), אייקונים, אריחים
│  ├─ Platform/                 # UIApplication.open, SFSafariViewController, רטט, Core Motion
│  ├─ Resources/                # Assets (אייקון, צבעים), Localizable.xcstrings (עברית)
│  └─ Supporting/Info.plist     # נוצר על ידי XcodeGen
├─ AppUITests/                  # בדיקות UI על סימולטור
├─ scripts/                     # בדיקת פרויקט וסביבה ב-Windows, הרצת בדיקות, CI, אייקון
├─ .github/workflows/ci.yml     # CI: ליבה על Linux, סקריפט Windows על Windows, אפליקציה מלאה על macOS
└─ docs/
```

## פתיחת שירות: הזרימה
```
הקשה על אריח
   │
   ▼
SafetyPolicy ──► נהיגה + וידאו?   ──► חסום (לא ניתן לביטול)
   │          ──► מצב לא ידוע + וידאו? ──► "הרכב חונה?" (אישור)
   ▼
LaunchPlanner  בונה רשימת ניסיונות לפי מצב הפתיחה, למשל ל-YouTube:
   1. https://www.youtube.com/  (Universal Link בלבד, בלי נפילה ל-Safari)
   2. youtube://
   3. הדפדפן הפנימי עם https://m.youtube.com/
   │
   ▼
LaunchExecutor  מנסה לפי הסדר ועוצר בהצלחה הראשונה
   ├─ אפליקציה נפתחה     ──► סיום
   ├─ דפדפן פנימי       ──► SFSafariViewController
   │    (כתובת שאינה http/https נחשבת לניסיון שנכשל, ולא קורסת)
   └─ הכול נכשל          ──► הודעה ברורה למשתמש
```
- **הקשה כפולה:** בזמן שהמערכת עוברת לאפליקציה אחרת, `HomeViewModel` מתעלם מהקשות נוספות (`isLaunching`). אם הדפדפן הפנימי כבר מוצג, `SafariBrowserPresenter` לא פותח עליו דפדפן שני.
- **דפדפן שלא נפתח:** אם אין חלון שאפשר להציג ממנו את הדפדפן, המשתמש מקבל הודעת "לא הצלחנו לפתוח" במקום ששום דבר לא יקרה.
- **חזרה למסך הבית:** אחרי פתיחה מוצלחת לא נשאר מצב ממתין: אין דיאלוג פתוח, אין הודעה ו-`isLaunching` כבוי. בחזרה לאפליקציה מסך הבית מוכן להקשה הבאה.
- Netflix היא חריג. האתר שלה לא מנגן ב-iPhone, ולכן הגיבוי שלה הוא דף האפליקציה ב-App Store ולא האתר.
- הגישה "נסה ופעל לפי התוצאה" היא מה ש-Apple ממליצה ב-iOS 27, ש-`canOpenURL` בו deprecated.

## שמירת הגדרות
- `UserPreferences` נשמר כ-JSON ב-`UserDefaults`, עם `schemaVersion`.
- **פענוח סלחני:**
  - מפתח חסר, או ערך מסוג לא נכון, מקבל ברירת מחדל. כל שדה בנפרד.
  - ברשימות (סדר, מועדפים, מוסתרים) כל פריט נבדק בנפרד. פריט פגום או שירות לא מוכר נזרק, ושאר הרשימה נשמרת.
  - ערך enum לא מוכר מקבל ברירת מחדל.
  - קובץ מגרסה חדשה יותר (`schemaVersion` גבוה יותר) נטען, והשדות המוכרים נשמרים.
  - מידע פגום מחזיר ברירות מחדל ולא קורס. **לפני שמשהו דורס אותו, הוא נשמר בעותק גיבוי** (`niv.car.media.preferences.unreadable-backup`), כדי שאפשר יהיה לשחזר.
- **מפתח הבטיחות הישן** `confirmBeforeParkedOnly` מגרסה 0.1.0 נקרא ומוזנח. אי אפשר לבטל דרכו את אישור החניה.
- **`reconciled(with:)`:** כשנוסף שירות בגרסה חדשה, הוא מצורף לסוף הסדר של המשתמש בלי לאבד את ההעדפות.
- **מזהי השירותים זהים ל-`data-id` באתר** (`youtube`, `waze`, `maps`, `tiktok`, `netflix`, `channel13`). כך אפשר לייבא בעתיד מועדפים מהאתר.

## נגישות ועיצוב
- **RTL:** מאולץ ברמת האפליקציה, והאייקונים מוגנים מהיפוך.
- **אזורי מגע:** אריחים בגובה 132pt לפחות, וכפתורים בגודל 44×44 לפחות (ההנחיה של Apple).
- **Dynamic Type:** הגופנים מתרחבים, והגריד עובר לפחות עמודות בגדלים נגישים.
- **VoiceOver:**
  - לכל אריח יש תווית ורמז.
  - לכל כפתור מועדף יש תווית ומצב "נבחר".
  - במסך הסידור יש פעולות "הזז למעלה" ו"הזז למטה".
- **גדלי מסך:** הגריד אדפטיבי, עם 2 עמודות באייפון קטן ויותר עמודות לרוחב. רוחב התוכן מוגבל ל-980pt.

## החלטות ומה נדחה
| החלטה | למה |
|---|---|
| SwiftUI + Observation, iOS 17+ | API מודרני. iOS 17 מכסה כמעט את כל המכשירים הפעילים |
| XcodeGen במקום `.xcodeproj` שמור | אין קונפליקטים, והפרויקט נבנה מקובץ טקסט אחד שאפשר לערוך מ-Windows |
| SFSafariViewController ולא WKWebView | Apple דורשת WebKit. SFSafariViewController מאובטח, משתף cookies עם Safari ופשוט יותר לתחזוקה |
| בלי לוגואים רשמיים | App Review 4.1(c) ו-5.2.1. יש מקום מוכן ב-Assets (`logo.<id>`) |
| בלי CarPlay scene | אין קטגוריה לגיטימית. ראה [CARPLAY.md](CARPLAY.md) |
| זיהוי חניה אוטומטי נדחה | Core Motion משמש רק כאות חד-כיווני לזיהוי נסיעה. הוא אינו מוכיח שהרכב חונה, ולכן מצב לא ידוע מחייב אישור מפורש בכל פתיחת וידאו. המנגנון הוא אמצעי עזר ולא נעילת בטיחות מוסמכת |

## זיהוי נסיעה (Core Motion)
```
CMMotionActivityManager ──► MotionDrivingMonitor (App/Platform)
                              │ ממיר כל עדכון ל-MotionReading
                              ▼
                       DrivingSignalFilter (בליבה, נבדק)
                              │ DrivingState: unknown / driving
                              ▼
                       HomeViewModel.updateDrivingState
```
- **מי מחזיק את המוניטור:** מופע יחיד נוצר ב-`AppEnvironment` (composition root) ומוזרק ל-`HomeViewModel` דרך הפרוטוקול `DrivingStateMonitoring`. המסך רק מדווח אם האפליקציה בחזית (`setDrivingMonitoringActive`).
- **מה נחשב נסיעה:** פעילות automotive ברמת ביטחון בינונית או גבוהה. רמת ביטחון נמוכה לא מתחילה מצב נסיעה, אבל גם לא מפסיקה מצב קיים.
- **השהיה אחרי הנסיעה (60 שניות):** כשהזיהוי נפסק, מצב הנסיעה נשמר עוד 60 שניות. כך קריאה חטופה של "לא ברכב" בפקק, או יציאה קצרה מהאפליקציה למרכז הבקרה, לא פותחות וידאו. השעון הוא `ContinuousClock`: שינוי השעה במכשיר לא מקצר את ההשהיה, והוא ממשיך לספור גם כשהמכשיר במצב שינה.
- **אף פעם לא "חונה":** שום קריאה מהחיישן לא מובילה ל-`parked`. בלי נסיעה מזוהה, המצב `unknown`, ווידאו דורש אישור.
- **נסיעה בזמן שחלון האישור פתוח:** החלון נסגר, ההפעלה הממתינה מבוטלת ומוצגת הודעת חסימה. גם לחיצה מאוחרת על "אישור" לא תפתח וידאו.
- **רכב חונה עם מנוע פועל:** Core Motion עשוי להמשיך לדווח "ברכב" גם אחרי עצירה. במקרה כזה וידאו נשאר חסום עד שהזיהוי מתעדכן. זו בחירה מכוונת לצד הבטוח.
- **מגבלות:** הזיהוי היוריסטי של Apple לא תמיד מדויק. ערך ההשהיה ושאר ההתנהגות **טרם נבדקו ברכב אמיתי**, ויש לבדוק אותם לפי [DEVICE_TEST_PLAN.md](DEVICE_TEST_PLAN.md).
- **בדיקות UI:** הפרמטר `-uiTestingDriving` מזריק `FixedDrivingMonitor(.driving)`, וכך נבדקת חסימת הווידאו בסימולטור.

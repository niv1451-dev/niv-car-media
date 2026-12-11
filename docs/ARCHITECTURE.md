# ארכיטקטורה

## עקרונות
1. **רוב הלוגיקה מחוץ ל-UI.** כל הכללים נמצאים במודול Swift טהור (`NivCarMediaCore`): השירותים, סדר הפתיחה, בטיחות, מועדפים, סידור ושמירת הגדרות. המודול נבנה ונבדק ב-macOS, ב-iOS, ב-Linux וב-Windows.
2. **שכבת האפליקציה דקה.** SwiftUI מציג את המסכים, ו-UIKit משמש רק לשלושה מתאמים: פתיחת URL, דפדפן פנימי ורטט.
3. **בלי תלויות חיצוניות.** רק Foundation, Observation, SwiftUI, UIKit ו-SafariServices. זה אומר טעינה מהירה, אפס סיכוני supply chain ואפס איסוף מידע.
4. **בלי רשת בזמן טעינה.** המסך נבנה מנתונים מקומיים מהפריים הראשון.

## מבנה התיקיות
```
niv-car-media/
├─ project.yml                  # הגדרת פרויקט Xcode (XcodeGen)
├─ Config/App.xcconfig          # הגדרות build. החתימה האישית בקובץ local שלא נשמר ב-git
├─ Packages/NivCarMediaCore/    # מודול הליבה, ללא UI
│  ├─ Sources/NivCarMediaCore/
│  │  ├─ Domain/                # ServiceID, MediaService, ServiceCatalog (6 השירותים)
│  │  ├─ Launch/                # LaunchPlanner, LaunchExecutor, SafetyPolicy
│  │  ├─ Preferences/           # UserPreferences (JSON עם גרסה), PreferencesStore
│  │  ├─ Presentation/          # HomeState (לוגיקה טהורה), HomeViewModel (@Observable)
│  │  └─ Support/               # RGBAColor
│  └─ Tests/NivCarMediaCoreTests/   # 53 בדיקות (Swift Testing)
├─ App/                         # אפליקציית iOS (SwiftUI)
│  ├─ Application/              # @main ו-composition root
│  ├─ Features/Home|Arrange|Settings/
│  ├─ DesignSystem/             # Theme (צבעים זהים לאתר), אייקונים, אריחים
│  ├─ Platform/                 # UIApplication.open, SFSafariViewController, רטט
│  ├─ Resources/                # Assets (אייקון, צבעים), Localizable.xcstrings (עברית)
│  └─ Supporting/Info.plist     # נוצר על ידי XcodeGen
├─ AppUITests/                  # בדיקות UI על סימולטור
├─ scripts/                     # בדיקת סביבה ב-Windows, הרצת בדיקות, CI, אייקון
├─ .github/workflows/ci.yml     # CI: ליבה על Linux, ואפליקציה מלאה על macOS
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
   └─ הכול נכשל          ──► הודעה ברורה למשתמש
```
- Netflix היא חריג. האתר שלה לא מנגן ב-iPhone, ולכן הגיבוי שלה הוא דף האפליקציה ב-App Store ולא האתר.
- הגישה "נסה ופעל לפי התוצאה" היא מה ש-Apple ממליצה ב-iOS 27, ש-`canOpenURL` בו deprecated.

## שמירת הגדרות
- `UserPreferences` נשמר כ-JSON ב-`UserDefaults`, עם `schemaVersion`.
- **פענוח סלחני:**
  - מפתח חסר מקבל ברירת מחדל.
  - שירות לא מוכר נזרק.
  - ערך enum לא מוכר מקבל ברירת מחדל.
  - מידע פגום מחזיר ברירות מחדל ולא קורס.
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
| זיהוי נסיעה (Core Motion) נדחה לשלב הבא | ה-API מוכן (`DrivingState`). דורש הרשאת Motion ובדיקה ברכב |

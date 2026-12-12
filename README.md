# NIV CAR MEDIA – אפליקציית iPhone

מרכז מדיה וניווט אישי בעברית: YouTube, Waze, Google Maps, TikTok, Netflix וערוץ 13 במסך אחד, בעיצוב כהה בסגנון מולטימדיה לרכב.

> **CarPlay:** Apple לא מאפשרת לאפליקציית "משגר" להופיע על מסך הרכב.
> - **Waze ו-Google Maps** עובדות ב-CarPlay דרך האפליקציות שלהן.
> - **שירותי וידאו** מיועדים ל-iPhone כשהרכב חונה.
>
> הפירוט המלא והמקורות: [docs/CARPLAY.md](docs/CARPLAY.md).

## מה יש בגרסה 0.1.12
- **מסך בית:**
  - 6 אריחים גדולים, נוחים למגע, עם צבעי המותגים
  - שעון והודעת בטיחות
  - סינון: הכול או מועדפים
- **מועדפים:** כוכב על כל אריח, וגם בלחיצה ארוכה.
- **סידור:** גרירה לשינוי הסדר, הסתרת שירותים, והחזרה לסדר המקורי.
- **פתיחה חכמה:**
  - האפליקציה של השירות נפתחת אם היא מותקנת.
  - אחרת האתר נפתח בדפדפן בתוך האפליקציה.
  - ל-Netflix הגיבוי הוא App Store.
  - יש גם מצבי "תמיד בדפדפן" ו-"Safari".
- **בטיחות:**
  - וידאו דורש אישור "הרכב חונה".
  - Core Motion משמש לזיהוי חיובי של פעילות רכב; אם מזוהה נסיעה, וידאו נחסם. היעדר זיהוי אינו הוכחה לחניה, ולכן נדרש אישור מפורש.
- **הגדרות נשמרות:** פתיחה, שעון, הודעת בטיחות, רטט ואיפוס. אישור חניה לפני וידאו הוא כלל בטיחות קבוע ואינו ניתן לביטול.
- **תמיכה ב-iPhone וב-iPad:** פריסת אריחים אדפטיבית, אנכי ואופקי, Dynamic Type, VoiceOver ו-RTL מלא.
- **טעינה מהירה:** אין תלויות חיצוניות ואין רשת בזמן הפתיחה.

## הרצת הבדיקות

ב-Windows אפשר להריץ בדיקת קדם-טיסה לפרויקט, לנכסי הממשק ולחבילת Swift:
```powershell
.\scripts\verify-project.ps1
```
הסקריפט מדווח בנפרד אם בדיקות iOS דורשות Mac עם Xcode. אפשר לדלג על בדיקות Swift עם `-SkipSwiftTests`.

בדיקות הליבה (59) רצות על macOS, Linux, WSL ו-Windows.

ב-macOS, Linux או WSL:
```bash
scripts/test-core.sh
```
ב-Windows, עם Swift ל-Windows:
```powershell
.\scripts\test-core.ps1
```
על Mac: Build מלא, בדיקות UI ובדיקות ליבה על סימולטור. דורש Xcode ו-XcodeGen.
```bash
scripts/ci-ios-test.sh
```

## פתיחה ב-Xcode (על Mac)
```bash
brew install xcodegen
```
```bash
xcodegen generate
```
```bash
open NivCarMedia.xcodeproj
```
לחתימה, צור את הקובץ `Config/Signing.local.xcconfig`. ההוראות נמצאות בתוך `Config/App.xcconfig`.

## תיעוד
| מסמך | תוכן |
|---|---|
| [docs/ENVIRONMENT_REPORT.md](docs/ENVIRONMENT_REPORT.md) | דוח הסביבה ומה חסר |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | מבנה הקוד, זרימת הפתיחה וההחלטות |
| [docs/CARPLAY.md](docs/CARPLAY.md) | בדיקת CarPlay מלאה, עם מקורות |
| [docs/PLATFORMS.md](docs/PLATFORMS.md) | Windows מול Mac, ו-Mac בענן |
| [docs/DEVICE_TEST_PLAN.md](docs/DEVICE_TEST_PLAN.md) | בדיקות ידניות על האייפון וברכב |
| [docs/WEB_APP_REVIEW.md](docs/WEB_APP_REVIEW.md) | ממצאים באתר הקיים |
| [CHANGELOG.md](CHANGELOG.md) | יומן שינויים |

## סימני מסחר
- YouTube, Waze, Google Maps, TikTok, Netflix וערוץ 13 הם סימני מסחר של בעליהם.
- האפליקציה מציגה סמלים ניטרליים ולא את הלוגואים הרשמיים.

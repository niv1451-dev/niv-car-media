# NIV CAR MEDIA – אפליקציית iPhone

מרכז מדיה וניווט אישי בעברית: YouTube, Waze, Google Maps, TikTok, Netflix וערוץ 13 במסך אחד, בעיצוב כהה בסגנון מולטימדיה לרכב.

> **CarPlay:** Apple לא מאפשרת לאפליקציית "משגר" להופיע על מסך הרכב.
> - **Waze ו-Google Maps** עובדות ב-CarPlay דרך האפליקציות שלהן.
> - **שירותי וידאו** מיועדים ל-iPhone כשהרכב חונה.
>
> הפירוט המלא והמקורות: [docs/CARPLAY.md](docs/CARPLAY.md).

## מה יש בגרסה 0.1.13
- **מסך בית:**
  - 6 אריחים גדולים, נוחים למגע, עם צבעי המותגים
  - שעון והודעת בטיחות
  - סינון: הכול או מועדפים
- **מועדפים:** כוכב על כל אריח, וגם בלחיצה ארוכה.
- **מסך ריק:** כשאין מה להציג, יש הסבר וכפתור שמתקן את המצב: "הצג את כל האפליקציות" או "פתח את מסך הסידור".
- **סידור:** גרירה לשינוי הסדר, הסתרת שירותים, והחזרה לסדר המקורי.
- **פתיחה חכמה:**
  - האפליקציה של השירות נפתחת אם היא מותקנת.
  - אחרת האתר נפתח בדפדפן בתוך האפליקציה.
  - ל-Netflix הגיבוי הוא App Store.
  - יש גם מצבי "תמיד בדפדפן" ו-"Safari".
  - הקשה כפולה לא פותחת פעמיים, וכשל פתיחה מציג הודעה ברורה במקום לקרוס.
- **בטיחות:**
  - וידאו דורש אישור "הרכב חונה".
  - Core Motion משמש לזיהוי חיובי של נסיעה. כשמזוהה נסיעה, וידאו נחסם, והחסימה נשארת עוד 60 שניות אחרי שהזיהוי נפסק.
  - היעדר זיהוי אינו הוכחה לחניה, ולכן נדרש אישור מפורש.
  - הזיהוי הוא אמצעי עזר. הוא **עוד לא נבדק ברכב אמיתי** ואינו מושלם.
- **הגדרות נשמרות:** פתיחה, שעון, הודעת בטיחות, רטט ואיפוס. אישור חניה לפני וידאו הוא כלל בטיחות קבוע ואינו ניתן לביטול.
- **תמיכה ב-iPhone וב-iPad:** פריסת אריחים אדפטיבית, אנכי ואופקי (ב-iPad כל ארבעת הכיוונים), Dynamic Type, VoiceOver ו-RTL מלא.
- **טעינה מהירה:** אין תלויות חיצוניות ואין רשת בזמן הפתיחה.

## הרצת הבדיקות

**ב-Windows: בדיקת הפרויקט.** הסקריפט רק קורא ולא משנה קבצים. הוראות מלאות בעברית: [docs/WINDOWS.md](docs/WINDOWS.md).
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\verify-project.ps1
```

**בדיקות הליבה (97)** רצות על macOS, Linux, WSL ו-Windows. הן הורצו בפועל ועברו על Swift 6.4.4 ב-Linux.

ב-macOS, Linux או WSL:
```bash
scripts/test-core.sh
```
ב-Windows, עם Swift ל-Windows:
```powershell
.\scripts\test-core.ps1
```
על Mac: Build מלא, 12 בדיקות UI ובדיקות הליבה על סימולטור. דורש Xcode ו-XcodeGen.
- **12.12.2026, GitHub Actions:** כל הבדיקות הורצו ועברו על ארבעה סימולטורים: iPhone 17 ו-iPad Pro 13 אינץ', כל אחד ב-iOS 26.5 וב-iOS 27.2.
- **בלי Mac:** מפעילים ידנית את ה-CI ב-GitHub Actions.
```bash
scripts/ci-ios-test.sh
```
אותו דבר על סימולטור iPad:
```bash
SIMULATOR_FAMILY=iPad scripts/ci-ios-test.sh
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
| [docs/WINDOWS.md](docs/WINDOWS.md) | בדיקת הפרויקט ב-Windows, צעד אחר צעד |
| [ENGINEERING_AUDIT.md](ENGINEERING_AUDIT.md) | ביקורת הנדסית של 0.1.12: ממצאים, תיקונים ותוצאות בדיקה |
| [docs/DEVICE_TEST_PLAN.md](docs/DEVICE_TEST_PLAN.md) | בדיקות ידניות על האייפון וברכב |
| [docs/WEB_APP_REVIEW.md](docs/WEB_APP_REVIEW.md) | ממצאים באתר הקיים |
| [CHANGELOG.md](CHANGELOG.md) | יומן שינויים |
| [CLAUDE.md](CLAUDE.md) | הקשר והנחיות ל-Claude Code, ורשימת המשימות הפתוחות |

## סימני מסחר
- YouTube, Waze, Google Maps, TikTok, Netflix וערוץ 13 הם סימני מסחר של בעליהם.
- האפליקציה מציגה סמלים ניטרליים ולא את הלוגואים הרשמיים.

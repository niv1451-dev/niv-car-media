# NIV CAR MEDIA – הנחיות ל-Claude

הקובץ הזה נטען אוטומטית בכל סשן של Claude Code בתיקייה הזו. הוא מעביר את ההקשר מהסשנים הקודמים, שרצו בענן.

## על הפרויקט
- **מה זה:** אפליקציית iPhone מקורית (SwiftUI, iOS 17 ומעלה) בעברית, שמרכזת את YouTube, Waze, Google Maps, TikTok, Netflix וערוץ 13.
- **עיצוב:** כהה, בסגנון מולטימדיה לרכב, עם כפתורים גדולים.
- **גרסה נוכחית:** 0.1.13. מה השתנה ומה אומת: `CHANGELOG.md` ו-`ENGINEERING_AUDIT.md`.
- **המכשירים של הבעלים:**
  - מחשב Windows. אין Mac.
  - iPhone 17 Pro עם iOS 27.2.1.
  - Seat Ateca 2020 עם CarPlay אלחוטי.
- **אתר קיים:** https://niv-car-media.vercel.app. קוד המקור שלו טרם נמצא.

## כללי עבודה (מהבעלים)
- **שפה:** לענות ולתעד בעברית. קוד, הערות בקוד והודעות commit באנגלית.
- **עצמאות:** לבצע בעצמך כל פעולה בטוחה, בלי לבקש אישור על כל צעד קטן.
- **לעצור ולבקש אישור לפני:**
  - פעולה בלתי הפיכה.
  - פעולה שעולה כסף (למשל Apple Developer Program, 99$ לשנה, או Mac בענן).
  - פעולה כלפי חוץ, כמו push או פרסום.
- **קבצים:** לא לדרוס ולא למחוק קובץ קיים בלי אישור. לא למחוק יכולת שעובדת. לא לשנות ארכיטקטורה בלי צורך מוכח.
- **אמת בדיווח:** לא לטעון שבדיקה עברה אם לא הורצה בפועל. להפריד תמיד בין "הורץ ועבר", "הורץ ונכשל" ו"לא הורץ".
- **Apple ו-Google:**
  - לא להשתמש ב-Private APIs.
  - לא לעקוף מגבלות בטיחות.
  - לא לבקש קטגוריית CarPlay מטעה. אין קטגוריית launcher. ראה `docs/CARPLAY.md`.
- **קישורים:** לא להמציא URL schemes או Universal Links. המצב המתועד נעול בבדיקה ב-`ServiceCatalogTests`.
- **זיהוי נסיעה:** לא להבטיח שהוא מושלם. מצב לא ידוע אף פעם אינו "חונה".
- **ממשק:** לשמור על RTL, עיצוב כהה ואזורי מגע של 44pt לפחות.
- **פרטיות:** לא להכניס לקבצים בפרויקט פרטים אישיים, מפתחות או סודות.

## מבנה ופקודות
| מה | איפה, או איך |
|---|---|
| לוגיקה (נבדקת ב-Windows, Linux ו-macOS) | `Packages/NivCarMediaCore`: שירותים, פתיחה, בטיחות, הגדרות, ViewModel |
| אפליקציית iOS | `App/` (SwiftUI). מתקמפל רק על Mac |
| בדיקות UI | `AppUITests/`. רק על Mac או ב-CI |
| בדיקת הפרויקט ב-Windows (קריאה בלבד) | `powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\verify-project.ps1` |
| דוח סביבה ב-Windows | `powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\check-env.ps1`. כותב `env-report.txt` |
| בדיקות ליבה | `swift test --package-path Packages/NivCarMediaCore` (דורש Swift) |
| Build ובדיקות iOS | `scripts/ci-ios-test.sh` על Mac, או ה-job "iOS build + all tests" ב-GitHub Actions |
| הגדרות הפרויקט | `project.yml` (XcodeGen). `.xcodeproj` נוצר ולא נשמר ב-git |

## מצב האימות (12.12.2026)
- **הורץ ועבר, בענן:**
  - 97 בדיקות ליבה על Swift 6.4.4 (Linux).
  - XcodeGen.
  - `verify-project.ps1` על PowerShell 7.
- **טרם הורץ:**
  - קומפילציה של קוד ה-iOS ו-12 בדיקות UI (אין Mac).
  - `verify-project.ps1` ב-Windows PowerShell 5.1.
  - בדיקות ליבה ב-Windows.
  - כל מה שב-`docs/DEVICE_TEST_PLAN.md` (iPhone ורכב).

## משימות פתוחות, לפי סדר
1. **בדיקה במחשב הזה:**
   - להריץ את `verify-project.ps1` ואת `check-env.ps1`.
   - לתעד את התוצאות ב-`docs/ENVIRONMENT_REPORT.md`, בסעיף חדש בשם "מחשב ה-Windows של הבעלים".
   - לתקן כל `[FAIL]` שנובע מהפרויקט.
2. **GitHub:**
   - הבעלים יצר ריפו ציבורי בשם `niv-car-media`. לוודא את הכתובת מולו.
   - לפני push: לוודא שאין סודות (`verify-project.ps1` בודק), ושהענף `main` הוא הנכון.
   - **לבקש אישור לפני ה-push הראשון.**
   - אחרי push: לוודא שה-jobs `core-linux` ו-`windows-check` עוברים. את ה-job של macOS מפעילים ידנית (workflow_dispatch).
3. **זיכרון Claude מהכונן החיצוני:**
   - הבעלים ביקש בעבר לשחזר את תיקיית הזיכרון של Claude מהכונן החיצוני, אחרי פירמוט.
   - היעד: `%USERPROFILE%\.claude\`, כולל `CLAUDE.md` ו-`projects\...\memory\`.
   - לבדוק מה יש בכונן ולהציג לבעלים לפני העתקה. לא לדרוס קבצים קיימים.
4. **קוד המקור של האתר:**
   - לחפש במחשב ובכונן החיצוני תיקייה של האתר (PWA עם `data-id` כמו `youtube`, `waze`, `maps`).
   - ממצאים ידועים באתר: `docs/WEB_APP_REVIEW.md`.
5. **החלטות של הבעלים:**
   - Apple Developer Program (בתשלום).
   - בחירת Mac בענן ל-Build ו-TestFlight. ראה `docs/PLATFORMS.md`.
6. **אחרי TestFlight:** בדיקות על האייפון וברכב לפי `docs/DEVICE_TEST_PLAN.md`, כולל כיול השהיית הנסיעה (`DrivingSignalFilter.defaultHoldDuration`).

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
  - Git מותקן במחשב. תיקיית ההתקנה שלו נוספה ל-PATH של המשתמש ב-12.12.2026. חלון שנפתח לפני כן לא מכיר את השינוי.
- **אתר קיים:** https://niv-car-media.vercel.app. קוד המקור המקורי לא נמצא. עותק של הקבצים מהאתר החי נמצא ב-`web/`.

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
- **הורץ ועבר, במחשב ה-Windows של הבעלים:**
  - `verify-project.ps1` ו-`check-env.ps1` ב-Windows PowerShell 5.1. פירוט ב-`docs/ENVIRONMENT_REPORT.md`.
- **הורץ ועבר ב-GitHub Actions (ריצה ראשונה, commit `baf4236`):**
  - `core-linux`: 97 בדיקות ליבה ב-13 קבוצות, על Swift 6.4.3.
  - `windows-check`: `verify-project.ps1` ב-Windows PowerShell 5.1 וב-PowerShell 7. בכל אחת 13 עברו ו-0 נכשלו.
  - ה-job של macOS לא הופעל (דילוג אוטומטי ב-push).
- **הורץ ועבר ב-GitHub Actions, על macOS (ריצה 5, הפעלה ידנית באישור הבעלים, commit `94d763a`):**
  - **הסביבה:** Xcode 26.6 (17F113), סימולטור iPhone 17 עם iOS 26.5, runner `macos-26-arm64`.
  - **ה-Build עבר:** XcodeGen ואז קומפילציה של האפליקציה ב-Swift 6 עם בדיקת concurrency מלאה. אין שגיאות ואין אזהרות קומפילציה בקוד.
  - **בדיקות UI:** 12 עברו, 0 נכשלו. **בדיקות ליבה על הסימולטור:** 97 ב-13 קבוצות עברו.
  - **התוצאות נשמרו ב-GitHub:** `TestResults`, בגודל של כ-0.8MB.
  - לא היה צריך לתקן שום דבר בקוד.
- **טרם הורץ:**
  - בדיקות UI על סימולטור iPad (`SIMULATOR_FAMILY=iPad`). ה-job מריץ רק iPhone.
  - Archive, חתימה ו-TestFlight (דורשים Apple Developer Program).
  - בדיקות ליבה ב-Windows (Swift לא מותקן).
  - כל מה שב-`docs/DEVICE_TEST_PLAN.md` (iPhone ורכב).

## משימות פתוחות, לפי סדר
1. **בדיקה במחשב הזה: בוצע (12.12.2026).**
   - שני הסקריפטים הורצו. התוצאות ב-`docs/ENVIRONMENT_REPORT.md`, בסעיף "מחשב ה-Windows של הבעלים".
   - לא היה `[FAIL]`. ב-`check-env.ps1` תוקנו שתי בעיות בדיווח.
   - תיקיית Git נוספה ל-PATH של המשתמש באישור הבעלים. חלונות חדשים מוצאים את Git.
2. **GitHub: בוצע (12.12.2026).**
   - **הריפו:** https://github.com/niv1451-dev/niv-car-media (ציבורי). נוצר ריק באישור הבעלים, וה-push הראשון של `main` עבר.
   - **לפני ה-push:** נבדקו כל הקבצים וכל ההיסטוריה. אין סודות, מיילים פרטיים או נתיבים מהמחשב. המחברים רשומים רק בכתובות noreply.
   - **אחרי ה-push:** `core-linux` ו-`windows-check` עברו (פירוט ב"מצב האימות").
   - **מכאן:** push רגיל בלבד, לא force. את ה-job של macOS מפעילים רק באישור הבעלים (workflow_dispatch).
   - **הערה:** האזהרה על `actions/checkout@v4` (Node.js 20, שהוצא משימוש) טופלה: עודכן ל-`@v7`, שרץ על Node.js 24. גם `actions/upload-artifact` ב-job של macOS עודכן מ-v4 ל-`@v7` (Node.js 24).
3. **זיכרון Claude מהכונן החיצוני: בוצע (12.12.2026).**
   - **מצב:** הגיבוי החדש בכונן כבר שוחזר בעבר, וכל הקבצים שבו קיימים במחשב בגרסה חדשה יותר. מהגיבוי הישן יותר הועתקו, באישור הבעלים, 3 קבצים עם מידע ייחודי, בלי לדרוס אף קובץ.
   - הבעלים ביקש בעבר לשחזר את תיקיית הזיכרון של Claude מהכונן החיצוני, אחרי פירמוט.
   - היעד: `%USERPROFILE%\.claude\`, כולל `CLAUDE.md` ו-`projects\...\memory\`.
   - לבדוק מה יש בכונן ולהציג לבעלים לפני העתקה. לא לדרוס קבצים קיימים.
4. **קוד המקור של האתר: בוצע (12.12.2026).**
   - **החיפוש:** נסרקו כונני המחשב והכונן החיצוני, כולל 578 קובצי HTML. אף קובץ לא מכיל את מזהי האריחים של האתר, ואין תיקיית `.vercel`. הקוד המקורי לא נמצא.
   - **הפתרון:** האתר סטטי. באישור הבעלים, `index.html`, `manifest.json` ו-`sw.js` הועתקו מהאתר החי לתיקייה `web/` בלי שינוי. לאתר אין קובצי אייקון. פרטים ב-`web/README.md`.
   - **השלב הבא:** התיקונים ב-`docs/WEB_APP_REVIEW.md`, והחלטה איך לפרוס את `web/` ל-Vercel.
   - לחפש במחשב ובכונן החיצוני תיקייה של האתר (PWA עם `data-id` כמו `youtube`, `waze`, `maps`).
   - ממצאים ידועים באתר: `docs/WEB_APP_REVIEW.md`.
5. **החלטות של הבעלים: ההשוואה מוכנה (12.12.2026). שלב 1 בוצע, ושלב 2 ממתין להחלטה.**
   - **ההשוואה:** `docs/APPLE_AND_CLOUD_MAC.md`, עם מחירים ומקורות. לא נרכש ולא נרשם שום דבר.
   - **ההמלצה בה:**
     1. להפעיל ידנית את ה-job של macOS. זה חינם, כי הריפו ציבורי. **בוצע באישור הבעלים, ועבר** (ריצה 5, ראה "מצב האימות").
     2. אם הוא עובר: Apple Developer Program (99$ לשנה). **ממתין להחלטה.**
     3. העלאה ל-TestFlight דרך Codemagic או GitHub Actions.
   - Apple Developer Program (בתשלום).
   - בחירת Mac בענן ל-Build ו-TestFlight. ראה `docs/PLATFORMS.md`.
6. **אחרי TestFlight:** בדיקות על האייפון וברכב לפי `docs/DEVICE_TEST_PLAN.md`, כולל כיול השהיית הנסיעה (`DrivingSignalFilter.defaultHoldDuration`).

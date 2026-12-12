# NIV CAR MEDIA – אפליקציית iPhone

מרכז מדיה וניווט אישי בעברית: YouTube, Waze, Google Maps, TikTok, Netflix וערוץ 13 במסך אחד, בעיצוב כהה בסגנון מולטימדיה לרכב.

> **CarPlay:** Apple לא מאפשרת לאפליקציית "משגר" להופיע על מסך הרכב.
> - **Waze ו-Google Maps** עובדות ב-CarPlay דרך האפליקציות שלהן.
> - **שירותי וידאו** מיועדים ל-iPhone כשהרכב חונה.
>
> הפירוט המלא והמקורות: [docs/CARPLAY.md](docs/CARPLAY.md).

## מה יש בגרסה 0.2.0
- **ארבעה עיצובים לבחירה** (הגדרות ← "בחירת עיצוב"). הבחירה חלה על כל האפליקציה ונשמרת גם אחרי סגירה ועדכון גרסה:
  1. **Noir** (ברירת המחדל): לילה ושמפניה, שעון דק גדול, מקשים עגולים.
  2. **Grand Touring:** יוקרה גרמנית, זכוכית כהה, תאורת אווירה סגולה-תכלת, שעון וכותרות בגופן סריף (Frank Ruhl Libre).
  3. **Corsa:** ספורט, צהוב על שחור קרבון, השעון בתוך מד בסגנון מד סל"ד, אריחים עם פינות חתוכות.
  4. **Pure:** טכנולוגי ומינימליסטי, שעון ענק דק, מודולים שטוחים ושורת צפייה קבועה בתחתית.
  - ערך שמור לא תקין, או התקנה ראשונה, מחזירים לעיצוב 1.
- **אזור נסיעה** בכל עיצוב, במקום נגן: שעה, תאריך, מצב הרכב (חונה, באישור חניה, בנסיעה, מצב נוסע) ושני כפתורי ניווט גדולים (Waze ו-Google Maps). בנסיעה כפתורי הניווט גדלים, ושירותי הווידאו מוצגים עם מנעול.
- **"האם אתה הנהג?"** כשמקישים על וידאו בזמן נסיעה (אפשר לכבות בהגדרות):
  - "כן, אני הנהג": וידאו חסום, ומוצעים כפתורי ניווט.
  - "לא, אני נוסע": מסך אישור, ואז מצב נוסע עם תג "מצב נוסע" וכפתור "אני הנהג". **בגרסה הזו וידאו נשאר חסום בנסיעה גם לנוסעים**, עד החלטת הבעלים אחרי הבדיקה המשפטית ([docs/LEGAL_REVIEW_PASSENGER_MODE.md](docs/LEGAL_REVIEW_PASSENGER_MODE.md)).
  - התשובה לא נשמרת, ונמחקת בסוף כל נסיעה ובכל הפעלה. היא לא הוכחה למי מחזיק את הטלפון.
- **מסך בית:**
  - 6 השירותים, באותו סדר ועם אותם קישורים כמו קודם
  - שעון והודעת בטיחות
  - סינון: הכול או מועדפים
- **מועדפים:** מסמנים במסך הסידור (★), בלחיצה ארוכה על שירות, או בפעולת VoiceOver.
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
- **הגדרות נשמרות:** עיצוב, פתיחה, שעון, הודעת בטיחות, רטט, שאלת הנהג ואיפוס. אישור חניה לפני וידאו הוא כלל בטיחות קבוע ואינו ניתן לביטול.
- **תמיכה ב-iPhone וב-iPad:** פריסת אריחים אדפטיבית, אנכי ואופקי (ב-iPad כל ארבעת הכיוונים), Dynamic Type, VoiceOver ו-RTL מלא.
- **טעינה מהירה:** אין תלויות חיצוניות ואין רשת בזמן הפתיחה.

## הרצת הבדיקות

**ב-Windows: בדיקת הפרויקט.** הסקריפט רק קורא ולא משנה קבצים. הוראות מלאות בעברית: [docs/WINDOWS.md](docs/WINDOWS.md).
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\verify-project.ps1
```

**בדיקות הליבה (127)** רצות על macOS, Linux, WSL ו-Windows. הן הורצו בפועל ועברו ב-Linux וב-macOS.

ב-macOS, Linux או WSL:
```bash
scripts/test-core.sh
```
ב-Windows, עם Swift ל-Windows:
```powershell
.\scripts\test-core.ps1
```
על Mac: Build מלא, 21 בדיקות UI ובדיקות הליבה על סימולטור. דורש Xcode ו-XcodeGen.
- **12.12.2026, GitHub Actions:** הבדיקות הורצו על ארבעה סימולטורים: iPhone 17 ו-iPad Pro 13 אינץ', כל אחד ב-iOS 26.5 וב-iOS 27.2. התוצאות של כל שלב ב-[CHANGELOG.md](CHANGELOG.md).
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
| [docs/RESEARCH_AND_PLAN_0.2.0.md](docs/RESEARCH_AND_PLAN_0.2.0.md) | מחקר JN-PLAY, מגבלות iOS ותוכנית 0.2.0 |
| [docs/LEGAL_REVIEW_PASSENGER_MODE.md](docs/LEGAL_REVIEW_PASSENGER_MODE.md) | בדיקה משפטית: וידאו לנוסע בזמן נסיעה |
| [App/Resources/Fonts/OFL.txt](App/Resources/Fonts/OFL.txt) | רישיון הגופן Frank Ruhl Libre (SIL OFL 1.1) |
| [docs/WEB_APP_REVIEW.md](docs/WEB_APP_REVIEW.md) | ממצאים באתר הקיים |
| [CHANGELOG.md](CHANGELOG.md) | יומן שינויים |
| [CLAUDE.md](CLAUDE.md) | הקשר והנחיות ל-Claude Code, ורשימת המשימות הפתוחות |

## סימני מסחר
- YouTube, Waze, Google Maps, TikTok, Netflix וערוץ 13 הם סימני מסחר של בעליהם.
- האפליקציה מציגה סמלים ניטרליים ולא את הלוגואים הרשמיים.

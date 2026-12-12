# מה אפשר ב-Windows, מה מחייב Mac, ואיך עושים Build בענן

## תמיכה במכשירים
- יעד האפליקציה מוגדר כעת ל-iPhone ול-iPad (`TARGETED_DEVICE_FAMILY = 1,2`).
- מסך הבית משתמש בגריד אדפטיבי ובמגבלת רוחב תוכן כדי לנצל מסכים רחבים בלי למתוח את האריחים.
- שינוי הגדרת היעד אינו תחליף לבדיקת ממשק: יש להריץ את בדיקות ה-UI על סימולטור iPhone ועל סימולטור iPad ב-Xcode לפני הפצה.

## מה אפשר לעשות ב-Windows
| משימה | איך |
|---|---|
| לערוך את כל הקוד | VS Code עם התוסף Swift (swiftlang.swift-vscode), או Cursor |
| להריץ את 55 בדיקות הליבה | **מומלץ:** WSL2 עם Ubuntu ו-Swift ל-Linux, ואז `scripts/test-core.sh`. בסביבת הבדיקה הנוכחית `swift build` עובר, אך `swift test` נתקע בקישור `libswiftObservation`; ה-workflow עודכן ל-Swift 6.4.3 על Ubuntu כדי להריץ את הבדיקות בסביבת Linux תואמת יותר. יש להמתין להרצת CI בפועל לפני שמאשרים הצלחה. **חלופה:** Swift ל-Windows (דורש Visual Studio Build Tools), ואז `scripts/test-core.ps1` |
| לשנות שירותים, קישורים, צבעים ותיאורים | `Packages/NivCarMediaCore/Sources/NivCarMediaCore/Domain/ServiceCatalog.swift`. הבדיקות יתפסו טעויות |
| לשנות את הגדרות הפרויקט | `project.yml` |
| לפתח את האתר (PWA) | Node.js ו-Vercel CLI |
| Build מלא, חתימה ו-TestFlight | דרך **Mac בענן** (ראה בהמשך). אחרי זה מתקינים באייפון מאפליקציית TestFlight, בלי Mac בכלל |

## מה מחייב Mac (מקומי או בענן)
- קומפילציה של SwiftUI ו-UIKit, והרצה על סימולטור.
- בדיקות UI (`AppUITests`).
- SwiftUI Previews.
- חתימת קוד, Provisioning ו-Archive.
- העלאה ל-App Store Connect ול-TestFlight.
- **CarPlay Simulator.** הוא חלק מ-"Additional Tools for Xcode" ורץ רק על macOS.
- התקנה ישירה מ-Xcode לאייפון דרך כבל או Wi-Fi.

## אפשרויות Mac בענן

> ⚠️ **האפשרויות האלה עולות כסף.** לא הפעלתי שום שירות בתשלום. המחירים הם לפי מה שידוע לי, ויש לאמת אותם לפני רכישה.

| אפשרות | מתאים ל | עלות (לאמת) | הערות |
|---|---|---|---|
| **GitHub Actions, macOS runner** | CI: Build ובדיקות | ריפו ציבורי: חינם. ריפו פרטי: דקות macOS נספרות פי 10 מתוך המכסה החינמית | **ה-workflow כבר מוכן** (`.github/workflows/ci.yml`). ה-job של macOS רץ רק בהפעלה ידנית, כדי לא לשרוף דקות |
| **Xcode Cloud** | Build, בדיקות ו-TestFlight עם חתימה אוטומטית | 25 שעות חישוב בחודש כלולות בחשבון המפתחים | צריך חשבון Apple Developer בתשלום. לבדוק אם אפשר לבצע את ההגדרה הראשונית בלי Xcode מקומי |
| Codemagic / Bitrise | Build ו-TestFlight | יש מסלולים חינמיים מוגבלים | נוח ל-Windows, הכול דרך הדפדפן |
| MacinCloud / MacStadium / AWS EC2 Mac | Mac מלא מרחוק (Xcode, Simulator, CarPlay Simulator) | בתשלום. ב-AWS יש הקצאה מינימלית של 24 שעות | הכי גמיש, הכי יקר |

### המסלול המומלץ לשימוש אישי, בלי Mac
1. **חשבון Apple Developer Program.** **בתשלום: 99$ לשנה.** בלי החשבון הזה אי אפשר להשתמש ב-TestFlight.
2. **GitHub Actions או Xcode Cloud:** Build, ואז Archive, ואז העלאה ל-App Store Connect.
3. **TestFlight Internal Testing:** בלי App Review, וההתקנה באייפון נעשית מאפליקציית TestFlight. ה-Build מחזיק 90 יום.

### מסלול חינמי, אם יש גישה זמנית ל-Mac
- Xcode עם Apple ID חינמי מאפשר התקנה ישירה לאייפון.
- **אבל:** האפליקציה פגה אחרי **7 ימים**, וצריך להפעיל Developer Mode באייפון.

## הוראות ל-Mac (כשיהיה)
פעם אחת:
```bash
brew install xcodegen
```
פעם אחת: צור את הקובץ `Config/Signing.local.xcconfig` עם:
- `DEVELOPMENT_TEAM`
- `PRODUCT_BUNDLE_IDENTIFIER` ייחודי

אחרי כל שינוי ב-`project.yml`:
```bash
xcodegen generate
```
פתיחת הפרויקט:
```bash
open NivCarMedia.xcodeproj
```
כל הבדיקות על סימולטור:
```bash
scripts/ci-ios-test.sh
```

# Apple CarPlay – בדיקת היתכנות ל-NIV CAR MEDIA

נבדק ב-11.12.2026. מקורות ראשיים:
- CarPlay Developer Guide, גרסה מ-13.10.2026
- App Review Guidelines, עדכון מ-16.10.2026
- WWDC26 session 212, "Rev up your CarPlay app"
- תיעוד ה-API ופורומי המפתחים של Apple

כל מה שסומן **"לא אומת"** נמצא רק בעיתונות או בתקצירי חיפוש, ויש לבדוק אותו שוב לפני שמסתמכים עליו.

## השורה התחתונה

1. **אפליקציית "משגר" (launcher) לא יכולה לקבל הרשאת CarPlay.** אין קטגוריה כזו. כל קטגוריה דורשת שהאפליקציה *עצמה* תספק את הפונקציה, למשל ניווט, אודיו או וידאו.
2. **Waze ו-Google Maps כבר מופיעות ב-CarPlay** דרך האפליקציות הרשמיות שלהן. זה הפתרון הנכון לנהיגה.
3. **YouTube, TikTok, Netflix וערוץ 13 לא קיימות כאפליקציות CarPlay.** וידאו על מסך הרכב אפשרי רק דרך AirPlay ממה שהאפליקציה של הספק עצמו, וגם זה רק ברכב שהיצרן שלו הפעיל תמיכה בזה. **אין שום אינדיקציה ש-Seat Ateca 2020 תומך בזה.** Netflix לא תומכת ב-AirPlay בכלל.
4. **המוצר הריאלי:** אפליקציית iPhone בעברית שפותחת את השירותים בצורה מהירה ובטוחה. היא לא מופיעה על מסך הרכב. למסך הרכב כדאי להשתמש באפליקציות ה-CarPlay של Waze ו-Google Maps.

## 1. קטגוריות CarPlay המותרות כיום

| קטגוריה | Entitlement | מ-iOS |
|---|---|---|
| Audio | `com.apple.developer.carplay-audio` | 14 |
| Communication | `com.apple.developer.carplay-communication` | 14 |
| Driving task | `com.apple.developer.carplay-driving-task` | 16 |
| EV charging | `com.apple.developer.carplay-charging` | 14 |
| Fueling | `com.apple.developer.carplay-fueling` | 16 |
| Navigation | `com.apple.developer.carplay-maps` | 12 |
| Parking | `com.apple.developer.carplay-parking` | 14 |
| Public safety | `com.apple.developer.carplay-public-safety` | 14 |
| Quick food ordering | `com.apple.developer.carplay-quick-ordering` | 14 |
| **Video (חדש)** | `com.apple.developer.carplay-video` | **27** |
| Voice-based conversation | `com.apple.developer.carplay-voice-based-conversation` | 26.4 |

- אפליקציה יכולה לקבל קטגוריה אחת בלבד. היוצא מן הכלל הוא טעינה + תדלוק.
- לפי WWDC26 אפשר לשלב Audio עם Video, אבל טבלת ה-Guide סותרת את זה.
- מקור: https://developer.apple.com/download/files/CarPlay-Developer-Guide.pdf
- ביוני 2026 Apple ציינה רק את Voice ו-Video כקטגוריות חדשות, וביקשה בקשות לקטגוריות נוספות דרך Feedback Assistant (https://developer.apple.com/forums/thread/831817).
- **Widgets ו-Live Activities ב-CarPlay** (iOS 26) לא דורשים Entitlement. זה כיוון עתידי אפשרי, למשל Live Activity שמציגה את השירות האחרון שנפתח. צריך לבדוק מה Apple מאפשרת להציג בהם.

## 2. וידאו ב-CarPlay

### AirPlay video כשהרכב חונה
- **בצד האפליקציה לא צריך Entitlement.** מ-WWDC26: אפליקציה שתומכת ב-AirPlay video לא צריכה שינויים. המשתמש בוחר את מסך הרכב בתפריט AirPlay.
- **בצד הרכב צריך תמיכה מהיצרן.** מהנדס Apple (יוני 2026): "Carmakers need to build and enable support for video in CarPlay" (https://developer.apple.com/forums/thread/831747). יחידות מולטימדיה רגילות לא מפרסמות יכולת וידאו (https://developer.apple.com/forums/thread/843374).
- **בזמן נסיעה הווידאו עובר לאודיו בלבד.** קיים ה-API `CPSessionConfiguration.supportsVideoPlayback`, מ-iOS 26.4.
- **לא אומת:** אין רשימה רשמית של רכבים נתמכים. הדרישה למסך 1920×1080 לפחות מופיעה רק בעיתונות.

### קטגוריית Video ב-iOS 27
- אפליקציה בקטגוריה הזו צריכה להיות "designed primarily to provide video playback services" וחייבת לתמוך ב-AirPlay.
- ברכבים שלא תומכים בווידאו האפליקציה מוסתרת.
- **NIV CAR MEDIA לא מנגנת וידאו בעצמה**, ולכן היא לא מתאימה לקטגוריה הזו. אם נבקש אותה, זו תהיה בדיוק "קטגוריה מטעה", וזה מה שביקשת להימנע ממנו.
- **לא אומת (עיתונות):** iOS 27.2 חסם עקיפות של אפליקציות צד שלישי כמו APTV, שהציגו YouTube ב-CarPlay. זה גם מסביר למה פתרונות כאלה לא יציבים ולא חוקיים מבחינת Apple.

## 3. תהליך קבלת Entitlement
1. בקשה בטופס בכתובת https://developer.apple.com/carplay/. נדרש חשבון Apple Developer בתשלום. בוחרים קטגוריה ומאשרים את ה-CarPlay Entitlement Addendum.
2. Apple בודקת את הבקשה. אם היא מאושרת, ה-Entitlement מתווסף לחשבון.
3. מפעילים את ה-Entitlement על ה-App ID, יוצרים Provisioning Profile חדש ומוסיפים את המפתח ל-Entitlements.plist.
4. **התבניות (templates):**
   - Grid ו-List מותרים בכל הקטגוריות.
   - Map מותר רק בניווט.
   - Now Playing מותר באודיו ובווידאו.
   - ב-Grid יש עד 8 כפתורים.
   - אסור להשתמש בתבנית למטרה שהיא לא נועדה לה (Guideline 7 ב-CarPlay Guide).
5. **תיקון להנחה מקובלת:** אפליקציה שיש לה Entitlement *יכולה* לפתוח אפליקציה אחרת על מסך CarPlay, דרך `CPTemplateApplicationScene.open(_:options:completionHandler:)`. השימוש המתועד הוא "לקבל הוראות הגעה או לבצע שיחה". אבל זה לא עוזר לנו, כי אין לנו קטגוריה שמקנה Entitlement.

## 4. בדיקה לכל שירות בנפרד

| שירות | אפליקציית CarPlay רשמית | AirPlay video מהאפליקציה | מסקנה ל-NIV CAR MEDIA |
|---|---|---|---|
| YouTube | אין | לא מתועד ב-Help של YouTube. יש דיווחים מקהילת המשתמשים (לא אומת) | iPhone בלבד. אם רוצים מוזיקה ברכב, YouTube Music תומכת ב-CarPlay |
| Waze | **יש** | – | פותחים את Waze. ברכב משתמשים באפליקציית ה-CarPlay של Waze |
| Google Maps | **יש** (iOS 12+) | – | כמו Waze |
| TikTok | אין. ה-CarPlay Guide אוסר במפורש רשתות חברתיות | לא אומת | iPhone בלבד, כשהרכב חונה |
| Netflix | אין | **לא.** הוסר ב-2019 ועדיין לא נתמך (https://help.netflix.com/en/node/133774) | iPhone בלבד, כשהרכב חונה |
| ערוץ 13 ("רשת 13+", App Store ID 322663128) | אין | לא אומת | iPhone בלבד, כשהרכב חונה |

## 5. Seat Ateca 2020
- **איזו יחידה יש ברכב שלך:** בגרסת הפייסליפט (יוני 2020) יש מסך 8.25" או Navi System Plus 9.2", ו-Full Link עם CarPlay אלחוטי. מקור: הודעת SEAT UK, https://www.seat.co.uk/about-seat/news-events/cars/new-seat-ateca-2020. רכב 2020 עם CarPlay **אלחוטי** הוא כנראה פייסליפט.
- **רזולוציית מסך:** לא אומת.
- **וידאו כשהרכב חונה:** לא נמצאה הודעה של SEAT, CUPRA או VW על תמיכה. Apple אומרת שהיצרן צריך לבנות את התמיכה, ולכן ההנחה היא שהרכב **לא** תומך.
- **בדיקה עצמית (2 דקות):**
  1. כשהרכב חונה ומחובר ל-CarPlay, פתח באייפון סרטון באפליקציה שתומכת ב-AirPlay, למשל Apple TV.
  2. הקש על סמל AirPlay.
  3. אם מסך הרכב מופיע ברשימה, יש תמיכה. אם לא, אין.
- **אין מגבלה מיוחדת אחרת ידועה:** Waze ו-Google Maps יעבדו ב-CarPlay כרגיל.

## 6. App Review – סיכונים ל"משגר"

| סעיף | מה כתוב בו | מה זה אומר לנו |
|---|---|---|
| **2.5.8** | "Apps that create alternate desktop/home screen environments will be rejected" | **הסיכון הגדול ביותר.** מוצר שהוא רק "מסך בית חלופי" עלול להידחות |
| 4.2 / 4.2.2 | האפליקציה חייבת לעשות יותר מאתר ארוז, ולא להיות בעיקר "collection of links" | צריך ערך משלה. ראה המלצות בהמשך |
| 4.2.3(i) | האפליקציה צריכה לעבוד גם בלי שאפליקציה אחרת מותקנת | יש לנו fallback לדפדפן או ל-App Store. **מכוסה** |
| 4.1(c), 5.2.1 | אסור להשתמש באייקונים או בסימני מסחר של אחרים בלי אישור | **לכן הקוד מציג סמלים ניטרליים** ולא את הלוגואים הרשמיים. יש מקום ב-Assets להוסיף לוגו רשמי, אחרי בדיקת ההנחיות של כל מותג |
| 5.2.3 | אסור להוריד מדיה | לא רלוונטי. אנחנו לא מורידים כלום |
| 2.5.6 | גלישה חייבת להיות דרך WebKit | אנחנו משתמשים ב-SFSafariViewController. **מכוסה** |
| 5.1.1(iv) | אסור לאסוף מידע על אפליקציות מותקנות | אנחנו לא משתמשים ב-`canOpenURL`. **מכוסה** |

**מה מוריד את הסיכון:**
- **אם האפליקציה לשימוש אישי בלבד:** להפיץ דרך **TestFlight Internal Testing**. ההפצה הזו לא עוברת App Review, אבל דורשת חשבון מפתח בתשלום, ו-Build מחזיק 90 יום.
- **אם רוצים לפרסם ב-App Store:** להוסיף ערך עצמאי, למשל:
  - Siri ו-App Intents ("פתח את Waze הביתה")
  - יעדים שמורים לניווט, עם קישורי `waze.com/ul` ו-`comgooglemaps://`
  - Widgets
  - זיהוי נסיעה שחוסם וידאו

## 7. פתיחת האפליקציות מתוך NIV CAR MEDIA

| שירות | הקישורים שהקוד מנסה, לפי הסדר | מקור |
|---|---|---|
| YouTube | `https://www.youtube.com/` (Universal Link), `youtube://` | Universal Link מתועד (YouTube Help 7174035). `youtube://` לא מתועד |
| Waze | `https://waze.com/ul` | מתועד: https://developers.google.com/waze/deeplinks |
| Google Maps | `comgooglemaps://`, ואז Maps URL | מתועד: https://developers.google.com/maps/documentation/urls/ios-urlscheme |
| TikTok | `https://www.tiktok.com/` | לא מתועד לפתיחה. ה-scheme `snssdk1233` מתועד רק לזיהוי, ולכן **לא בשימוש** |
| Netflix | `https://www.netflix.com/`, `nflx://`, ואז App Store | לא מתועד |
| ערוץ 13 | `https://13tv.co.il/tv-guide/` (Universal Link), ואז האתר | לא מתועד |

**iOS 27:**
- `canOpenURL` הוא deprecated, ואפשר להצהיר על עד 25 schemes בלבד.
- הקוד שלנו **לא** משתמש ב-`canOpenURL`. הוא מנסה לפתוח ומטפל בכישלון, כמו ש-Apple ממליצה. לכן אין צורך ב-`LSApplicationQueriesSchemes`.

את הקישורים שמסומנים "לא מתועד" צריך לאמת על המכשיר. ראה [DEVICE_TEST_PLAN.md](DEVICE_TEST_PLAN.md).

## 8. מה לא נעשה, ולא ייעשה
- אין שימוש ב-Private APIs.
- אין ניסיון להציג וידאו על מסך הרכב בעקיפה, למשל בשיטה של APTV, CarBridge או jailbreak.
- אין בקשה לקטגוריה שלא משקפת את מה שהאפליקציה עושה.

## 9. 0.2.0: "האם אתה הנהג?" ומצב נוסע (12.12.2026)
המחקר המלא, כולל ההשוואה ל-JN-PLAY Car Browser ול-JN-PLAY M3U: [RESEARCH_AND_PLAN_0.2.0.md](RESEARCH_AND_PLAN_0.2.0.md).
הבדיקה המשפטית: [LEGAL_REVIEW_PASSENGER_MODE.md](LEGAL_REVIEW_PASSENGER_MODE.md).

- **רק באייפון:** השאלה ומצב הנוסע קיימים רק במסך האייפון. NIV CAR MEDIA לא מופיעה במסך הרכב, ושם iOS והרכב ממשיכים לחסום וידאו בנסיעה. מצב נוסע לא משנה שם כלום.
- **לא הוכחה:** ל-iOS אין דרך לדעת מי מחזיק את הטלפון, ואם המסך נראה ממושב הנהג. מצב "מיקוד נהיגה" לא נגיש לאפליקציות. התשובה היא הצהרה של המשתמש, היא לא נשמרת, והיא נמחקת בסוף כל נסיעה ובכל הפעלה.
- **0.2.1, החלטת הבעלים מ-12.12.2026: נוסע שאישר פותח וידאו באייפון בזמן נסיעה.** `SafetyPolicy.passengerVideoWhileDrivingEnabled = true`. הנהג, מי שלא ענה, וכולם כשהשאלה כבויה, עדיין חסומים. `verify-project.ps1` נכשל אם `SafetyPolicy` מפסיק לחסום את הנהג.
- **אין צורך בהרשאה מיוחדת מ-Apple:** אין Entitlement, אין חלון הרשאה חדש, ואין שינוי בהצהרת הפרטיות.
- **App Store:** יש סיכון בבדיקה של Apple (סעיף 1.4.5, שימוש במכשיר באופן שמסכן). ב-TestFlight לבדיקה פנימית אין בדיקה כזו.

### מה מצב נוסע משנה ב-CarPlay, ומה לא
| | באייפון | במסך הרכב (CarPlay) |
|---|---|---|
| NIV CAR MEDIA | כל ששת השירותים נפתחים לנוסע | לא מופיעה. אין לה קטגוריית CarPlay, ואין קטגוריה לאפליקציה שפותחת אפליקציות אחרות או מציגה וידאו |
| וידאו בנסיעה | YouTube, TikTok, Netflix וערוץ 13 נפתחים לנוסע | iOS והרכב חוסמים לכל אפליקציה. מצב נוסע לא משנה את זה, ואין שום ניסיון לעקוף |
| AirPlay לרכב (iOS 26 ומעלה) | – | עובד רק בחניה, ורק ברכב שהיצרן הפעיל בו את התכונה. לא בדקנו אם ה-Ateca 2020 תומכת |
| Waze ו-Google Maps | נפתחים מהאפליקציה, לכולם | מופיעים במסך הרכב דרך ה-CarPlay של האפליקציות שלהם |
| צליל של וידאו שנפתח באייפון | – | ייתכן שיושמע ברמקולי הרכב דרך CarPlay. זו התנהגות של iOS, ולא נבדקה |

**מה היה דרוש כדי שמצב נוסע ישנה גם את מסך הרכב:** אין דרך כזו. Apple לא מאפשרת לאף אפליקציה להציג וידאו במסך הרכב בזמן נסיעה, גם לא עם הרשאה מיוחדת, ומצב "מיקוד נהיגה" של iOS לא נגיש לאפליקציות.

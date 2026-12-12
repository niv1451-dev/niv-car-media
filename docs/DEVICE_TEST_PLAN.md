# תוכנית בדיקה על iPhone וברכב

את הבדיקות האלה אי אפשר להריץ אוטומטית. מריצים אותן אחרי ההתקנה הראשונה (TestFlight או Xcode), על iPhone 17 Pro עם iOS 27.2.1.

## א. פתיחת שירותים (מצב "באפליקציה, אם מותקנת")
סמן ✅ או ❌, וכתוב מה נפתח בפועל.

| שירות | האפליקציה מותקנת: נפתחת האפליקציה? | האפליקציה לא מותקנת: מה נפתח? (צפוי: האתר בדפדפן הפנימי) |
|---|---|---|
| YouTube | | |
| Waze | | |
| Google Maps | | |
| TikTok | | |
| Netflix | | (צפוי: **App Store**) |
| ערוץ 13 | | |

- **הקישורים שמסומנים "לא מתועד":** `youtube://`, `nflx://`, Universal Links של TikTok, Netflix וערוץ 13. אם אחד מהם לא עובד, מעדכנים את `ServiceCatalog.swift` ומריצים את הבדיקות.
- **מצב "בדפדפן בתוך NIV CAR MEDIA":** כל אתר נפתח בתוך האפליקציה, וכפתור הסגירה מחזיר למסך הבית.
- **מצב "ב-Safari":** האתר נפתח ב-Safari.

## ב. בטיחות
- [ ] הקשה על YouTube, TikTok, Netflix או ערוץ 13 במצב רכב לא ידוע מציגה בקשת אישור מפורשת שהרכב חונה.
- [ ] "ביטול" לא פותח כלום.
- [ ] טקסט האישור מציין במפורש שהמשתמש מאשר שהרכב חונה, וממליץ לבטל אם הרכב אינו חונה בבטחה.
- [ ] אם מצב הנהיגה מסומן `driving`, פתיחת כל שירות וידאו נחסמת גם לאחר הצגת בקשת אישור.
- [ ] Waze ו-Google Maps נפתחות בלי שאלת חניה.
- [ ] אין מתג שמבטל את אישור החניה; גם אם קיימת העדפה ישנה שמורה, היא אינה עוקפת את מדיניות הבטיחות.
- [ ] לא מסיקים שהרכב חונה רק מפני שהטלפון אינו מזהה תנועה. במצב לא ידוע נדרשת בקשת אישור.

## ג. התאמה אישית ושמירה
- [ ] סימון מועדף (☆) ומעבר ל"מועדפים ★" מציגים רק את המועדפים.
- [ ] במסך הסידור: גרירה משנה את הסדר, והסתרה (👁) מעלימה את השירות.
- [ ] **סגירה מלאה של האפליקציה ופתיחה מחדש:** המועדפים, הסדר, ההסתרה וההגדרות נשמרו.
- [ ] "איפוס כל ההגדרות" מחזיר את מצב ברירת המחדל.

## ד. תצוגה ונגישות
- [ ] אנכי ואופקי: הגריד מסתדר, ושום דבר לא נחתך.
- [ ] גודל טקסט מקסימלי (הגדרות ← נגישות ← תצוגה וגודל טקסט): הטקסט קריא ואין חפיפות.
- [ ] VoiceOver: כל אריח מוקרא בשם ובתיאור, וכפתור המועדף מוקרא בנפרד.
- [ ] השעון מתעדכן ומוצג בפורמט 24 שעות.

## ה. ברכב (Seat Ateca 2020, CarPlay אלחוטי)
- [ ] Waze ו-Google Maps מופיעות ב-CarPlay (האפליקציות שלהן) ועובדות.
- [ ] **בדיקת AirPlay video**, כשהרכב חונה:
  1. פתח סרטון ב-Apple TV.
  2. הקש על AirPlay.
  3. בדוק אם מסך הרכב מופיע. תעד את התוצאה ב-[CARPLAY.md](CARPLAY.md), סעיף 5.
- [ ] NIV CAR MEDIA **לא** מופיעה ב-CarPlay. זה צפוי ונכון.


## Core Motion safety checks (0.1.4)

- On first launch, verify the iOS Motion & Fitness permission prompt is understandable.
- With permission allowed and automotive activity detected, verify video launch is blocked and any pending parked-confirmation dialog is dismissed.
- With permission denied/unavailable, verify state remains unknown and video still requires explicit parked confirmation.
- When the phone is stationary, verify the app does not automatically mark the vehicle parked.
- Background and foreground the app; verify state resets to unknown and monitoring resumes only while active.
- Test on a mounted iPhone in the actual Seat Ateca and on foot; do not treat simulator results as vehicle validation.


## Settings motion-status checks (0.1.5–0.1.10)

- Open Settings while the app is active and verify that the motion-status row is visible and accessible.
- When the monitor reports `.unknown`, the Hebrew label must say that parking confirmation is still required; it must not say that the vehicle is parked.
- When automotive motion is positively classified, the label must say driving was detected and video is blocked.
- Background the app and return to it. The state should reset to unknown until a fresh activity update arrives.
- Verify that video still asks for explicit parked confirmation in unknown state, and that a driving state blocks the launch even if a confirmation dialog was already open.
- These checks require a real iPhone and must not be marked complete based only on simulator or Linux tests.

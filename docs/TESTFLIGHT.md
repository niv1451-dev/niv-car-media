# העלאה ל-TestFlight מ-GitHub Actions, צעד אחרי צעד

המדריך הזה מיועד לשלב שאחרי אישור החשבון ב-Apple Developer Program. כל הצעדים נעשים בדפדפן, בלי Mac.

**הגרסה שתועלה עכשיו: 0.2.1.** הגרסה נלקחת מ-`MARKETING_VERSION` ב-`project.yml`. מספר ה-Build הוא מספר ההרצה של ה-workflow, או המספר שכותבים ב-**build_number**. הרצת הניסיון של 0.2.1 עברה ב-12.12.2026 (פירוט בסוף המדריך).

> 🔒 **המפתח הפרטי (קובץ `.p8`) הוא כמו סיסמה לחשבון המפתחים.**
> - הוא נכנס רק ל-GitHub Secrets.
> - אסור להדביק אותו בצ'אט, גם לא עם Claude, במייל, בקובץ בפרויקט או בצילום מסך.
> - `scripts/verify-project.ps1` נכשל אם קובץ `.p8` נמצא בתוך תיקיית הפרויקט.

## מה ה-workflow עושה
הקובץ הוא `.github/workflows/testflight.yml`.
- **מופעל רק ידנית:** הוא אף פעם לא רץ לבד, גם לא אחרי push.
- **מה קורה בהפעלה:**
  1. בונה את האפליקציה בתצורת Release, עם Xcode 27.2.
  2. חותם עליה באופן אוטומטי, עם תעודת ההפצה ש-Apple שומרת בענן.
  3. מעלה אותה ל-TestFlight, לבדיקה פנימית בלבד.
- **עלות:** בחינם, כי הריפו ציבורי.
- **משך:** בערך 10–20 דקות.

## מה צריך לפני שמתחילים
- חשבון Apple Developer Program מאושר.
- גישה ל-App Store Connect (https://appstoreconnect.apple.com) ולחשבון Apple Developer (https://developer.apple.com/account), עם אותו Apple ID.

## צעד 1: רישום מזהה האפליקציה (Bundle ID)
1. נכנסים ל-https://developer.apple.com/account ובוחרים **Certificates, IDs & Profiles**.
2. בתפריט: **Identifiers**, ואז הכפתור **+**.
3. בוחרים **App IDs**, ואז **Continue**. בוחרים **App**, ואז **Continue**.
4. ממלאים:
   - **Description:** `NIV CAR MEDIA`
   - **Bundle ID:** בוחרים **Explicit** וכותבים `com.nivcarmedia.app`
   - **Capabilities:** לא מסמנים כלום. האפליקציה לא צריכה הרשאות מיוחדות.
5. לוחצים **Continue**, ואז **Register**.

> אם Apple אומר שהמזהה תפוס, בוחרים מזהה אחר, למשל `com.<משהו-שלך>.nivcarmedia`. אחר כך מגדירים אותו ב-GitHub, בצעד 5ב.

## צעד 2: יצירת האפליקציה ב-App Store Connect
1. נכנסים ל-https://appstoreconnect.apple.com, ואז **Apps**, הכפתור **+**, ו-**New App**.
2. ממלאים:
   - **Platforms:** iOS
   - **Name:** השם שיוצג ב-App Store. השם חייב להיות ייחודי בכל החנות. אם `NIV CAR MEDIA` תפוס, מוסיפים מילה. אפשר לשנות אותו אחר כך.
   - **Primary Language:** Hebrew
   - **Bundle ID:** המזהה מצעד 1
   - **SKU:** קוד פנימי שרק אתה רואה, למשל `nivcarmedia-001`
   - **User Access:** Full Access
3. לוחצים **Create**.

## צעד 3: מזהה הצוות (Team ID)
1. נכנסים ל-https://developer.apple.com/account, ואז **Membership details**.
2. מעתיקים את **Team ID**: 10 תווים, אותיות ומספרים. הוא נכנס ל-GitHub בצעד 5.

## צעד 4: יצירת מפתח App Store Connect API
1. ב-App Store Connect: **Users and Access**, הלשונית **Integrations**, ואז **App Store Connect API**.
2. אם זו הפעם הראשונה, לוחצים **Request Access** ומאשרים את התנאים. זה מיידי.
3. בלשונית **Team Keys** לוחצים **Generate API Key**, או **+**.
4. ממלאים:
   - **Name:** `GitHub TestFlight`
   - **Access:** **Admin**
     - **למה Admin:** הוא נחוץ לחתימה האוטומטית בענן. מפתח בהרשאה נמוכה יותר מקבל את השגיאה "Cloud signing permission error".
     - **המחיר:** זו גם הסיבה שהמפתח רגיש, ושומרים אותו רק ב-GitHub Secrets.
5. לוחצים **Generate**. בשורה של המפתח החדש רושמים שני נתונים:
   - **Key ID:** 10 תווים.
   - **Issuer ID:** מופיע מעל הטבלה, בצורה `xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx`.
6. לוחצים **Download API Key**, ונשמר קובץ בשם `AuthKey_<Key ID>.p8`.
   - ⚠️ **אפשר להוריד אותו רק פעם אחת.** אם הוא אבד, יוצרים מפתח חדש ומבטלים את הישן (ראה "אם המפתח דלף").
   - **לא שומרים אותו בתוך תיקיית הפרויקט.**

## צעד 5: הכנסת הנתונים ל-GitHub Secrets
1. נכנסים ל-https://github.com/niv1451-dev/niv-car-media.
2. **Settings**, ואז **Secrets and variables**, ואז **Actions**.
3. בלשונית **Secrets** לוחצים **New repository secret**, ויוצרים ארבעה סודות, אחד אחרי השני:

| שם (בדיוק כך) | מה מדביקים |
|---|---|
| `APP_STORE_CONNECT_KEY_ID` | ה-Key ID מצעד 4 |
| `APP_STORE_CONNECT_ISSUER_ID` | ה-Issuer ID מצעד 4 |
| `APP_STORE_CONNECT_KEY_P8` | **כל התוכן** של קובץ ה-`.p8`. פותחים אותו ב-Notepad, Ctrl+A, Ctrl+C, ומדביקים. כולל השורה הראשונה, שבה כתוב BEGIN PRIVATE KEY בין מקפים, והשורה האחרונה, שבה כתוב END PRIVATE KEY |
| `APPLE_TEAM_ID` | ה-Team ID מצעד 3 |

- **אחרי השמירה:** GitHub לא מציג את הערכים יותר לאף אחד, גם לא לך. אם טעית, לוחצים על הסוד ומחליפים את הערך.
- **ביומני הריצה:** GitHub מסתיר אוטומטית ערכי סודות, ומציג `***` במקומם.
- **הקובץ שהורדת:** אחרי שהסוד נשמר, מומלץ להעביר את ה-`.p8` למנהל סיסמאות, או למחוק אותו מתיקיית ההורדות. תמיד אפשר ליצור מפתח חדש.

**5ב. רק אם שינית את ה-Bundle ID בצעד 1:**
1. באותו מסך, בלשונית **Variables**, לוחצים **New repository variable**.
2. שם: `APP_BUNDLE_ID`. ערך: המזהה שבחרת.
3. זה לא סוד, ולכן זה נשמר כמשתנה ולא כסוד.

## צעד 6: הרצה
1. בריפו: **Actions**, ומשמאל **TestFlight**.
2. לוחצים **Run workflow**. הענף הוא `main`.
   - **build_number:** משאירים ריק. אז מספר ה-Build הוא מספר ההרצה של ה-workflow. הרצת הניסיון של 0.2.1 הייתה ריצה 2, ולכן ההרצה האמיתית הראשונה תקבל מספר גבוה יותר, למשל 3. הרצת ניסיון לא מעלה כלום, ולכן המספרים שלה לא תופסים מקום אצל Apple.
   - **dry_run:** משאירים כבוי.
3. לוחצים **Run workflow**, ומחכים לסימן ✅ (10–20 דקות).
4. **בודקים ביומן את שלב Archive.** צריכה להופיע בו השורה `Archived: version 0.2.1, build <מספר>, bundle ID com.nivcarmedia.app`. את מספר ה-Build רושמים: לפיו מזהים את ההתקנה באייפון בצעד 7.

> **הרצת ניסיון (dry_run) אפשרית כבר עכשיו, לפני אישור החשבון.**
> - **מה היא עושה:** מסמנים **dry_run**, וה-workflow בונה ארכיון Release בלי חתימה ובלי העלאה. לא צריך שום סוד, וזה בחינם.
> - **מה היא בודקת:** שהבנייה בתצורת Release עובדת, ושקובץ הפרטיות נכנס לאפליקציה.
> - **מה היא לא בודקת:** את החתימה ואת ההעלאה.

## צעד 7: התקנה באייפון
1. ב-App Store Connect: האפליקציה, ואז **TestFlight**. ה-Build מופיע במצב **Processing** לכמה דקות.
2. **Internal Testing**: לוחצים **+** ליצירת קבוצה, למשל `אני`, ומוסיפים את עצמך כבודק.
   - ה-Build מסומן "לבדיקה פנימית בלבד". הוא לא יכול להגיע לבודקים חיצוניים או ל-App Store, וזה בכוונה.
3. באייפון: מתקינים את האפליקציה **TestFlight** מה-App Store, ונכנסים עם אותו Apple ID.
4. **NIV CAR MEDIA** מופיעה ב-TestFlight. לוחצים **Install**.
5. **מוודאים שהותקנה הגרסה הנכונה.** הגרסה מוצגת תמיד בצורה `0.2.1 (מספר Build)`, למשל `0.2.1 (3)`:
   - **באפליקציה TestFlight:** מתחת לשם האפליקציה, או ב-**Previous Builds**.
   - **ב-NIV CAR MEDIA, בתחתית מסך הבית:** `NIV CAR MEDIA · 0.2.1 (3)`. זה מופיע בכל ארבעת העיצובים.
   - **ב-NIV CAR MEDIA, בהגדרות:** בסעיף "אודות", בשורה "גרסה".
   - המספר שבסוגריים צריך להיות זהה למספר שנרשם בצעד 6. אם הוא שונה, ב-TestFlight לוחצים על ה-Build הנכון ומתקינים אותו.
6. **תוקף:** כל Build תקף 90 יום. אחריהם מריצים שוב את צעד 6.
7. **אחרי ההתקנה:** הבדיקות באייפון וברכב לפי [DEVICE_TEST_PLAN.md](DEVICE_TEST_PLAN.md).

## תקלות נפוצות
| מה כתוב בשגיאה | מה עושים |
|---|---|
| `Missing repository secrets` | אחד הסודות חסר, או שהשם שלו לא מדויק. חוזרים לצעד 5 |
| `These secrets do not look right` | הסוד קיים, אבל הערך לא בצורה הנכונה. למשל ב-`.p8` חסרות שורות BEGIN/END. מחליפים את הערך בצעד 5 |
| `Cloud signing permission error` | למפתח אין הרשאת Admin. יוצרים מפתח חדש עם Admin בצעד 4, ומחליפים את שלושת סודות המפתח |
| `No suitable application records were found` | האפליקציה לא נוצרה ב-App Store Connect, או שנוצרה עם Bundle ID אחר. חוזרים לצעד 2 |
| `bundle version must be higher` | כבר הועלה Build עם המספר הזה. מריצים שוב, וכותבים ב-**build_number** מספר גבוה יותר |
| `No profiles for` או `bundle identifier is not available` | ה-Bundle ID לא נרשם או תפוס. חוזרים לצעד 1, ואם צריך מגדירים את `APP_BUNDLE_ID` בצעד 5ב |
| שגיאת חתימה אחרת בשלב **Sign and upload** | זו ההרצה הראשונה של שיטת החתימה הזו בפרויקט. שולחים ל-Claude את **הודעת השגיאה בלבד**, בלי שום סוד |

## אם המפתח דלף, או אם יש ספק
1. **מבטלים את המפתח:** App Store Connect, ואז **Users and Access**, **Integrations** ו-**App Store Connect API**. בשורת המפתח לוחצים **Revoke**. המפתח מפסיק לעבוד מיד.
2. **יוצרים מפתח חדש:** לפי צעד 4.
3. **מעדכנים את הסודות:** את שלושת סודות המפתח, לפי צעד 5.

## מה נבדק ומה עדיין לא
### גרסה 0.2.1: הרצת ניסיון (`dry_run=true`), ריצה 2 של TestFlight, 12.12.2026
**עברה בניסיון הראשון, בלי תיקונים.** הקישור להרצה: https://github.com/niv1451-dev/niv-car-media/actions/runs/49032313487
- **מה הורץ:** commit `102f043`, הפעלה ידנית באישור הבעלים.
- **ה-Archive:** תצורת Release, למכשיר iOS אמיתי (`generic/platform=iOS`, arm64), עם Xcode 27.2 (27B52) וה-SDK של iOS 27.2.
- **בלי חתימה:** `CODE_SIGNING_ALLOWED=NO`.
- **בלי סודות ובלי העלאה:**
  - בריפו היו 0 סודות ו-0 משתנים.
  - השלבים "Check the signing secrets" ו-"Sign and upload to TestFlight" דולגו.
  - שום דבר לא הועלה ל-App Store Connect או ל-TestFlight.
- **התוצאה:** `** ARCHIVE SUCCEEDED **`, ובשורת הבדיקה של ה-workflow: `Archived: version 0.2.1, build 2, bundle ID com.nivcarmedia.app`. קובץ הפרטיות נמצא בתוך האפליקציה שבארכיון.
- **התאמה ל-iPhone 17 Pro:**
  - arm64, הארכיטקטורה של ה-iPhone 17 Pro.
  - גרסת iOS מינימלית 17.0, כלומר מתאים ל-iOS 27.2.1.
  - משפחת מכשירים: iPhone ו-iPad.
- **שגיאות:** אין.
- **אזהרות בקוד:** אין אזהרות הידור.
- **הודעות ביומן שאינן מהקוד:**
  - הודעת המידע הרגילה של Xcode: האפליקציה לא משתמשת ב-App Intents.
  - 30 שורות `DVTAssertions: Warning ... SimDevice native architecture is nil`. הן נוגעות לסימולטורים של Apple Watch ושל Apple TV שמותקנים במחשב של GitHub. ארכיון למכשיר לא משתמש בהם, והן לא קשורות לאפליקציה.
- **משך:** 96 שניות. בחינם, כי הריפו ציבורי.

### מה עדיין לא הורץ
- **החתימה וההעלאה.** הן דורשות חשבון מאושר. ההרצה הראשונה בלי `dry_run`, אחרי צעד 5, תהיה הבדיקה האמיתית שלהן.
- **שיטת החתימה עוד לא נוסתה אף פעם:** ארכיון בלי חתימה, וחתימה בענן רק בשלב הייצוא. אם יש שגיאה בשלב **Sign and upload**, ראה "תקלות נפוצות".
- **ההתקנה באייפון והבדיקות בו.** לפי [DEVICE_TEST_PLAN.md](DEVICE_TEST_PLAN.md).

### היסטוריה: גרסה 0.1.13
- **ריצה 1 של TestFlight (הרצת ניסיון, 12.12.2026):** `** ARCHIVE SUCCEEDED **`, גרסה 0.1.13, Build 1, עם Xcode 27.2, ב-76 שניות.
- **הרלוונטיות:** אחריה נוספו ארבעת העיצובים, הגופן ומצב נוסע. לכן היא כבר לא מעידה על הגרסה הנוכחית, והקובע הוא ריצה 2.

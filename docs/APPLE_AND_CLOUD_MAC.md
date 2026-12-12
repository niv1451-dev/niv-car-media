# משימה 5: Apple Developer Program ו-Mac בענן

**נבדק:** 12.12.2026.
- **לא נרכש ולא נרשם שום דבר.**
- **עדכון:** ה-job של macOS הופעל ידנית באישור הבעלים (ריצה 5), ועבר בחינם: Build, 12 בדיקות UI ו-97 בדיקות ליבה. ראה "מצב האימות" ב-`CLAUDE.md`.
- המחירים לקוחים מהאתרים הרשמיים כשהיה אפשר. מחיר ממקור משני מסומן "(מקור משני)".
- מחירים משתנים. לפני רכישה לאמת בדף התשלום עצמו.

## תקציר והמלצה
- **בלי Apple Developer Program אין TestFlight.** זה התשלום היחיד שבאמת חובה: 99$ לשנה.
- **Mac בענן לא חייב לעלות כסף.** הריפו ציבורי, ולכן ה-runner הרגיל של macOS ב-GitHub Actions חינמי, בלי הגבלה. ה-job "iOS build + all tests" כבר מוכן ב-`.github/workflows/ci.yml`.
- **המסלול המומלץ, לפי הסדר:**
  1. **להפעיל ידנית את ה-job של macOS** (רק באישור הבעלים). זה חינם, ולא דורש חשבון Apple. כך נדע לראשונה אם קוד ה-iOS מתקמפל ואם 12 בדיקות ה-UI עוברות. **בוצע ועבר (12.12.2026).**
  2. **רק אם הוא עובר:** להירשם ל-Apple Developer Program. את ההרשמה והתשלום הבעלים עושה בעצמו.
  3. **להעלות ל-TestFlight**, באחת משתי דרכים:
     - **Codemagic:** הכי פשוט מ-Windows. הכל בדפדפן, והחתימה אוטומטית.
     - **GitHub Actions:** חינם בלי הגבלה, אבל דורש יותר הגדרות בקובץ ה-CI.

## א. Apple Developer Program
| נושא | פרטים |
|---|---|
| מחיר | **99$ לשנה.** נגבה במטבע המקומי, והסכום המדויק מוצג רק בזמן ההרשמה. מתחדש אוטומטית. לא מוחזר בביטול באמצע השנה |
| מה מקבלים | TestFlight, חתימה להפצה, App Store Connect, מפתח API להעלאה מהענן, ו-25 שעות Xcode Cloud בחודש |
| בלי החשבון | התקנה רק מ-Xcode על Mac, עם Apple ID חינמי. האפליקציה פגה אחרי 7 ימים |
| הרשמה כאדם פרטי (Individual) | צריך Apple ID עם אימות דו-שלבי. אם האפליקציה תפורסם פעם ב-App Store, השם הפרטי של הבעלים יוצג בה כמוכר. ב-TestFlight Internal Testing לשימוש אישי זה לא רלוונטי |

## ב. איפה בונים ומעלים (Mac בענן)
| אפשרות | עלות לפרויקט הזה | חתימה והעלאה ל-TestFlight | מגבלות | מ-Windows |
|---|---|---|---|---|
| **GitHub Actions** (`macos-latest`) | **חינם, בלי הגבלה,** כי הריפו ציבורי (runner רגיל). בריפו פרטי: 0.062$ לדקה אחרי המכסה החודשית | אפשרי, עם מפתח App Store Connect API שנשמר כסוד בריפו. לחתימה בענן צריך מפתח בתפקיד Admin. דורש להוסיף job | אין ממשק גרפי ואין סימולטור אינטראקטיבי | ✅ ה-Build והבדיקות כבר מוכנים |
| **Codemagic** | 500 דקות בחודש חינם, על Mac M2, בחשבון אישי. אחר כך 0.095$ לדקה | **חתימה אוטומטית:** Codemagic יוצר תעודה ופרופיל בלי Mac. מעלים את מפתח ה-API בדפדפן | הדקות החינמיות רק לחשבון אישי. Build אחד בכל פעם | ✅ הכל בדפדפן |
| **Xcode Cloud** | 25 שעות בחודש כלולות ב-99$. מעבר לזה: 100 שעות ב-49.99$ לחודש | חתימה ו-TestFlight מובנים | **את ה-workflow הראשון חייבים להגדיר ב-Xcode, על Mac** | ⚠️ צריך Mac פעם אחת |
| **MacinCloud** (השכרה) | בערך 1–1.25$ לשעה. החבילה הקטנה היא 25 שעות, בערך 31$ (מקור משני) | ידני, דרך Xcode | Mac משותף. בחבילה הזולה אין הרשאות מנהל | ✅ דרך שולחן עבודה מרוחק |
| **Scaleway** Mac mini M4 | מ-0.22€ לשעה, **מינימום 24 שעות** (בערך 5.3€ ליום). מנוי חודשי: בערך 149€ (מקור משני) | ידני, דרך Xcode | הקצאה מינימלית של 24 שעות | ✅ דרך שולחן עבודה מרוחק |
| **AWS EC2 Mac** | בערך 1.23$ לשעה (M4), **מינימום 24 שעות** (בערך 30$ ליום) (מקור משני) | ידני | הכי יקר, ויש תשלום נוסף על אחסון | ❌ לא מומלץ |

**CarPlay Simulator** דורש Mac מלא (MacinCloud או Scaleway). בפרויקט הזה אין תמיכת CarPlay (ראה [CARPLAY.md](CARPLAY.md)), ולכן הוא לא נחוץ כרגע.

## ג. עלות משוערת לשנה הראשונה, לשימוש אישי
| מסלול | עלות |
|---|---|
| **המומלץ:** GitHub Actions ל-Build, Codemagic או GitHub Actions ל-TestFlight, ו-Apple Developer | **99$ לשנה.** בהיקף של הפרויקט הזה, כל השאר בחינם |
| Xcode Cloud | 99$ לשנה, ועוד השכרת Mac ליום אחד להגדרה הראשונה (בערך 5–30$) |
| Mac מושכר לכל העבודה | 99$ לשנה, ועוד בערך 149€ לחודש (Scaleway, מנוי חודשי) |

## ד. ההחלטות שנדרשות מהבעלים
1. ~~האם להפעיל ידנית את ה-job של macOS ב-GitHub Actions?~~ **הוחלט ובוצע (12.12.2026): ה-Build וכל הבדיקות עברו.**
2. **אחרי Build שעובר: הרשמה ל-Apple Developer Program** (99$ לשנה). הבעלים נרשם ומשלם בעצמו.
3. **דרך ההעלאה ל-TestFlight:** Codemagic (פשוט יותר) או GitHub Actions (חינם בלי הגבלה, יותר הגדרות).

## ה. מה עדיין לא ידוע
- **המחיר המדויק בשקלים.** הוא מוצג רק בזמן ההרשמה.
- ~~האם קוד ה-iOS מתקמפל~~ **כבר ידוע: מתקמפל, וכל הבדיקות עוברות על iPhone 17 ועל iPad Pro 13 אינץ', ב-iOS 26.5 וב-iOS 27.2** (12.12.2026, ריצה 10). עדיין לא נבדקו: Archive וחתימה.
- **מחירי MacinCloud, AWS והמנוי החודשי של Scaleway** נלקחו ממקורות משניים מנובמבר–דצמבר 2026.

## מקורות
- Apple: [Xcode Cloud: שעות כלולות ומחירים](https://developer.apple.com/xcode-cloud/), [הגדרת ה-workflow הראשון ב-Xcode](https://developer.apple.com/documentation/xcode/configuring-your-first-xcode-cloud-workflow)
- GitHub Docs: [חיוב GitHub Actions: runner רגיל חינמי בריפו ציבורי](https://docs.github.com/en/billing/concepts/product-billing/github-actions), [מחירי runners](https://docs.github.com/en/billing/reference/actions-runner-pricing)
- Codemagic Docs: [מחירים](https://docs.codemagic.io/billing/pricing/), [חתימה אוטומטית ל-iOS](https://docs.codemagic.io/yaml-code-signing/signing-ios/), [העלאה ל-App Store Connect](https://docs.codemagic.io/yaml-publishing/app-store-connect/)
- Scaleway: [Mac mini M4](https://www.scaleway.com/en/mac-mini-m4/). AWS: [שאלות נפוצות על EC2 Mac (מינימום 24 שעות)](https://aws.amazon.com/ec2/instance-types/mac/faqs/)
- מקורות משניים: [MacinCloud, נובמבר 2026](https://macbox.build/guides/macincloud-alternatives/), [מחירי AWS EC2 Mac](https://macyou.co/blog/aws-ec2-mac-pricing-explained), [Apple Developer Program 2026](https://www.vibecodeapp.com/docs/guides/apple-developer-account)

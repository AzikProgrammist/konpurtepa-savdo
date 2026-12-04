# KONPURTEPA SAVDO

Konpurtepa aholisi uchun OLX uslubidagi mahalliy e'lonlar platformasi. Xaridor va sotuvchi telefon yoki shaxsiy chat orqali kelishadi. Platforma to'lov, yetkazib berish yoki bitim kafolatini taqdim etmaydi.

## 1. Supabase sozlash

1. Supabase loyihangizda **SQL Editor** ni oching.
2. `supabase-schema.sql` faylini to'liq ishga tushiring.
3. **Project Settings → API** bo'limidan Project URL va Publishable key (yoki legacy anon key) oling.
4. `supabase.js` ichidagi quyidagi joylarni almashtiring:

```js
export const SUPABASE_URL = 'YOUR_SUPABASE_URL';
export const SUPABASE_ANON_KEY = 'YOUR_SUPABASE_PUBLISHABLE_OR_ANON_KEY';
```

Faqat publishable/anon kalit ishlating. `service_role` yoki secret key'ni frontendga hech qachon qo'ymang.

## 2. Google login sozlash

1. Supabase Dashboard → Authentication → Providers → Google ni yoqing.
2. Google Cloud Console'da OAuth Client yarating.
3. Google Client ID va Client Secret'ni Supabase Google provider sozlamalariga kiriting.
4. Supabase Authentication → URL Configuration ichida Site URL va Redirect URLs'ga GitHub Pages manzilingizni kiriting. Masalan: `https://USERNAME.github.io/REPOSITORY/`.
5. Google OAuth consent screen'ni sozlang.

## 3. Ishga tushirish

ES module va Supabase CDN ishlatilgani uchun faylni `file://` orqali ochmang. GitHub Pages yoki lokal HTTP serverdan foydalaning. Lokal test uchun VS Code Live Server mos keladi.

GitHub Pages:
1. ZIP'ni oching va ichidagi fayllarni repository root-д байршуулна (root papkaga joylang).
2. GitHub → Settings → Pages → Deploy from a branch → `main` / `/ (root)` tanlang.
3. `supabase.js` kalitlarini kiritgach saytni qayta yuklang.

## 4. Admin tayinlash

Birinchi marta o'zingiz Google orqali ro'yxatdan o'ting. So'ng Supabase SQL Editor'da o'z user UUID'ingizni toping (Authentication → Users) va quyidagini bajaring:

```sql
update public.profiles set role = 'admin' where id = 'YOUR-USER-UUID';
```

Hozirgi admin UI minimal. Role maydoni RLS siyosatlarida admin huquqini beradi; admin moderation ekranini alohida yakunlash kerak.

## 5. APK

Bu loyiha PWA sifatida tayyorlangan. Android APK chiqarish uchun web manzilni HTTPS orqali ishga tushiring, keyin Trusted Web Activity (Bubblewrap) yoki Android Studio wrapper orqali APK/AAB yig'ing. APK va web bitta Supabase backenddan foydalanadi.

## Muhim cheklovlar va keyingi ishlar

- Hozir Supabase ulanmagan bo'lsa, faqat demo e'lonlar ko'rinadi; demo e'lonlardan chat ochilmaydi.
- URL/key qo'shilmaguncha Google login, serverga e'lon yozish, rasm yuklash va real chat ishlamaydi.
- E'lon rasmlari uchun `listing-images` public bucket yaratiladi. Bu e'lon rasmlarini ommaga ko'rish uchun; maxfiy hujjat yoki shaxsiy surat saqlamang.
- Chat matnlari faqat suhbat a'zolariga RLS orqali ochiq. Supabase Realtime uchun `messages` jadvali publication'ga qo'shilgan bo'lishi kerak; Dashboard → Database → Publications'da `supabase_realtime` ichida `messages` borligini tekshiring.
- Foydalanuvchi manzili ixtiyoriy profil ma'lumoti. Mahalla aholisi ekanini tekshirish yo'q.
- Offline rejim yo'q. Service worker faqat PWA o'rnatish imkoniyatiga yordam beradi, ma'lumotlarni cache qilmaydi.
- Frontenddagi admin sahifasi va to'liq moderation workflow hali keyingi iteratsiyada kengaytiriladi.

## Fayllar

- `index.html` — sahifalar tuzilishi
- `style.css` — responsive dizayn
- `app.js` — UI va asosiy amallar
- `supabase.js` — Supabase konfiguratsiyasi
- `supabase-schema.sql` — database, RLS va storage siyosatlari
- `manifest.json`, `sw.js` — PWA sozlamalari

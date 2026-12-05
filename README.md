# KONPURTEPA SAVDO — qayta yig‘ilgan loyiha

Mahalliy e’lonlar platformasi. GitHub Pages (web) va Android wrapper bir xil Supabase backenddan foydalanishi mumkin.

## Muhim
- `supabase.js` ichidagi `SUPABASE_URL` va `SUPABASE_ANON_KEY` maydonlari ataylab bo‘sh qoldirilgan.
- Faqat Supabase Project URL va Publishable/anon public key kiriting. `service_role` yoki secret keyni hech qachon frontendga joylamang.
- URL/key bo‘lmasa sayt demo rejimida ochiladi; haqiqiy login, e’lon joylash, chat, sevimlilar va admin sozlamalari serverga ulanmaydi.
- Platforma to‘lov, yetkazib berish yoki bitim kafolatini bermaydi.

## O‘rnatish
1. Supabase → SQL Editor’da `supabase-schema.sql` faylini to‘liq ishga tushiring.
2. Supabase → Authentication → Providers → Google’da Google provider’ni sozlang.
3. Google OAuth client’ga Supabase’da ko‘rsatilgan Callback URL’ni redirect URI sifatida qo‘shing.
4. Supabase → Authentication → URL Configuration’da Site URL va Redirect URL’ga `https://azikprogrammist.github.io/konpurtepa-savdo/` kiriting.
5. `supabase.js` ichiga Project URL va Publishable key kiriting.
6. Fayllarni GitHub repository root’iga joylang, `.nojekyll` bo‘sh faylini saqlang, Pages → `main` / `(root)` tanlanganini tekshiring.
7. Saytga Google orqali kiring. Birinchi foydalanuvchiga admin huquqini Supabase SQL Editor’dan UUID bo‘yicha bering:

```sql
update public.profiles set role='admin' where id='AUTH_USER_UUID';
```

Admin paneli → Profil → Admin paneli → Dizayn sozlamalari orqali logo, nom, shior, ranglar va fon naqshi boshqariladi.

## Eslatma
- Realtime faqat `messages` uchun yoqiladi; SQL fayl publication’ga qo‘shishga urinadi. Dashboard’da `supabase_realtime` ichida `messages` borligini tekshiring.
- `listing-images` public bucket: e’lon rasmlari va logo URL’lari ommaga ko‘rinadi. Maxfiy hujjat yuklamang.
- Chat, favorites va profil funksiyalari Supabase sozlangach ishlaydi.
- `sw.js` offline ma’lumot cache qilmaydi. Ilova internet talab qiladi.
- Android APK uchun keyin PWA/TWA yoki Capacitor wrapper yig‘iladi.

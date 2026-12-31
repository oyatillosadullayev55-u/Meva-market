# Meva Market

[![GitHub Actions](https://github.com/oyatillosadullayev55-u/Meva-market/actions/workflows/market-checks.yml/badge.svg)](https://github.com/oyatillosadullayev55-u/Meva-market/actions/workflows/market-checks.yml)

Flutter’da yozilgan meva do‘koni. Katalog, sevimlilar, savat va buyurtmalar tarixi o‘zbek, rus va ingliz tillarida ishlaydi. Buyurtmalarni serverda saqlash uchun Python va SQLite xizmati bor.

> **Standart APK demo rejimida ishlaydi.** Buyurtmani tasdiqlash savatni tozalaydi va qurilmadagi tarixga demo yozuvini qo‘shadi. Pul yechilmaydi va kuryer chaqirilmaydi.

## Xarid jarayoni

1. Mahalliy profil uchun sinov ismi va telefon raqamini kiriting. SMS orqali tasdiqlash yo‘q.
2. Mahsulotni uch tildan birida qidiring. Masalan, `olma`, `apple` va `яблоко` bir mahsulotni topadi. Kategoriya, sevimlilar va narx yoki reyting saralashini birga ishlatish mumkin.
3. Mahsulotni kartadan yoki batafsil oynadan savatga qo‘shing. Bitta mahsulotdan 1–99 birlik olish mumkin. O‘chirilgan qatorni **Qaytarish** tugmasi bilan tiklang.
4. Savatni tekshiring. Hisobga 15 000 so‘m yetkazish bahosi qo‘shiladi. Tasdiqlashdan oldin ortga qaytsangiz, savat saqlanadi.

### Qurilmada saqlanadigan ma’lumotlar

[BasketStore](lib/services/basket_store.dart) savat, sevimlilar va oxirgi 30 ta buyurtma xulosasini mahalliy xotirada saqlaydi. Profil kaliti telefon raqamining raqamli qismidan hisoblanadi. **Shu qurilmada ayni raqamni kiritgan odam tarixni ko‘ra oladi.** Sinov raqamidan foydalaning. Ilova ma’lumotlari tozalansa, saqlangan yozuvlar ham o‘chadi.

## Mahalliy ishga tushirish

Dart `^3.13.4` bilan mos Flutter SDK kerak. Versiya talablari [pubspec.yaml](pubspec.yaml) faylida. Android uchun SDK va emulyator yoki USB orqali ulangan telefon tayyorlang.

```bash
git clone https://github.com/oyatillosadullayev55-u/Meva-market.git
cd Meva-market
flutter doctor
flutter pub get
flutter run
```

## Buyurtma serverini sinash

Python 3.11 yoki yangiroq versiya bilan loyiha ildizidan bajaring. Tashqi Python kutubxonalari talab qilinmaydi.

```bash
python3 -m unittest discover -s backend
cd backend
python3 orders.py
```

[Server](backend/orders.py) `127.0.0.1:8080` manzilida ishlaydi. SQLite fayli sukut bo‘yicha ishchi papkada `orders.sqlite3` nomi bilan yaratiladi. Boshqa yo‘l uchun `ORDER_DB` muhit o‘zgaruvchisini belgilang.

Ikkinchi terminalda sinov buyurtmasini yuboring. Namuna bazaga yozuv qo‘shadi.

```bash
curl -i http://127.0.0.1:8080/orders \
  -H 'Content-Type: application/json' \
  -d '{"request_id":"1234567890abcdef1234567890abcdef","items":{"1":2},"total":45000}'
```

Ikki birlik olma uchun hisob 2 × 15 000 + 15 000 = 45 000 so‘m. [Katalog](lib/data/mock_data.dart) va serverdagi `PRICES` bir xil bo‘lishi kerak.

| HTTP | Natija |
| --- | --- |
| 201 | Yangi buyurtma saqlandi. Javobda `receipt` va `total` qaytadi. |
| 200 | Xuddi shu so‘rov qayta yuborildi. Avvalgi chek qaytadi. |
| 400 | So‘rov shakli, mahsulot kodi yoki miqdori noto‘g‘ri. |
| 409 | Narx server hisobiga mos emas yoki shu identifikator boshqa savat uchun ishlatilgan. |
| 503 | Bazaga murojaat qilib bo‘lmadi. |

## Ilovani serverga ulash

[OrderApi](lib/services/order_api.dart) faqat HTTPS manzilini qabul qiladi. Lokal server oldiga ishonchli sertifikatli HTTPS proksi o‘rnating. Quyidagi namunaviy manzilni qurilmadan ochiladigan haqiqiy manzil bilan almashtiring.

```bash
flutter run --dart-define=ORDER_URL=https://example.com/orders
```

Ilova mahsulot kodlari, miqdorlar, jami summa va tasodifiy so‘rov identifikatorini yuboradi. Ism va telefon yuborilmaydi. Bir sessiyada o‘zgarmagan savatni qayta yuborish avvalgi identifikatordan foydalanadi. Server tasdig‘i olinmasa, savat qoladi.

Xizmat sinov uchun mo‘ljallangan. Ommaviy foydalanishdan oldin autentifikatsiya, so‘rov cheklovlari, monitoring va zaxira nusxalarini sozlash kerak. Web mijoz uchun bir xil domen yoki mos proksi kerak.

## Test va Android APK

Loyiha papkasida quyidagi buyruqlarni bajaring.

```bash
flutter test
flutter analyze --no-fatal-infos
flutter build apk --debug
```

Lokal APK `build/app/outputs/flutter-apk/app-debug.apk` manziliga yoziladi. [GitHub Actions](https://github.com/oyatillosadullayev55-u/Meva-market/actions/workflows/market-checks.yml) sahifasida muvaffaqiyatli yakunlangan ishni oching. **Artifacts** bo‘limidagi `Meva-market-debug` arxivini yuklab, ichidagi APK’ni ajrating. GitHub sinov arxivini 14 kun saqlaydi.

[Flutter testlari](test/shop_state_test.dart) qidiruv, profil bo‘yicha ajratish, tarix va miqdor chegarasini tekshiradi. [API testlari](backend/test_orders.py) parallel takroriy buyurtmalar va noto‘g‘ri qiymatlarni tekshiradi.

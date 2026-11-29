# ArtDuit

Web pencatat keuangan pribadi: catat pemasukan dan pengeluaran lewat chat, pantau saldo semua bank dan e-wallet.
Situs statis (HTML, CSS, JS) + Supabase (login dan database PostgreSQL). Tanpa proses build.

## 1. Siapkan Supabase (gratis)
1. Buat proyek di https://supabase.com.
2. Buka **SQL Editor**, tempel seluruh isi `supabase/schema.sql`, lalu **Run**.
3. Buka **Authentication > Providers > Email**. Untuk uji coba cepat, matikan "Confirm email". Untuk produksi, biarkan menyala.
4. Buka **Project Settings > API**. Salin **Project URL** dan **anon public key** ke `config.js`.
   Jangan pernah memakai `service_role` key di situs ini.

## 2. Coba di komputer
Jalankan `python3 -m http.server 8000` di folder ini, lalu buka http://localhost:8000.

## 3. Online (pilih salah satu, cukup unggah folder ini)
- **Vercel**: `npx vercel --prod` di folder ini, atau impor repo GitHub (Framework: Other, tanpa build command).
- **Netlify**: seret folder ke https://app.netlify.com/drop.
- **Cloudflare Pages** atau **GitHub Pages**: unggah folder apa adanya.

Setelah dapat alamat situs, buka Supabase **Authentication > URL Configuration**, isi **Site URL** dengan alamat itu
(dan tambahkan ke Redirect URLs) agar email konfirmasi mengarah ke situsmu.

## Keamanan dan cara kerja
- Anon key memang boleh ada di frontend. Datamu dilindungi Row Level Security: tiap pengguna hanya bisa membaca dan mengubah datanya sendiri.
- Database memvalidasi transaksi (nominal > 0, jenis, wallet milik sendiri) dan mencegah transaksi ganda lewat `idempotency_key`.
- Saldo dihitung database (view `wallet_balances`), bukan chatbot. Nominal disimpan sebagai bilangan bulat Rupiah.
- Chatbot berbasis aturan (tanpa API AI berbayar). Transfer antar dompet dikenali tetapi belum dijalankan.

## File
- `index.html`: seluruh aplikasi · `config.js`: URL dan anon key Supabase · `supabase/schema.sql`: tabel, RLS, view saldo

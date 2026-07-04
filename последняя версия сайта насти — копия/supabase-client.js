/* ═══════════════════════════════════════════════════════
   ПОДКЛЮЧЕНИЕ К SUPABASE — общий файл для всех страниц.
   Подключается через <script src="...supabase-client.js">
   ПОСЛЕ библиотеки @supabase/supabase-js (см. <head> каждой страницы).
   Создаёт глобальную переменную `sb` — ей пользуются все остальные
   скрипты сайта для запросов к базе (sb.from('places').select(...) и т.д.)
═══════════════════════════════════════════════════════ */
const SUPABASE_URL = 'https://jagpqmxwhfhxsfpztuce.supabase.co';
const SUPABASE_KEY = 'sb_publishable_AmI2dwiHNpD2T8W0x7ZVNA__wjoP5EJ';
const sb = supabase.createClient(SUPABASE_URL, SUPABASE_KEY);

-- ============================================================
-- СХЕМА БАЗЫ ДАННЫХ ДЛЯ «АПСНЫ ГИД»
-- Этот файл — единственный источник правды по структуре базы.
-- Можно запускать целиком сколько угодно раз (Supabase → SQL Editor →
-- New query → вставить весь файл → Run) — ничего не задвоится и не сломается,
-- при этом актуальные категории/правила всегда подтянутся, даже если раньше
-- была запущена более старая версия этого файла.
-- ============================================================

-- ГЛАВНАЯ ТАБЛИЦА: places (заведения — кафе, магазины, такси и т.д.)
create table if not exists places (
  id             text primary key,               -- уникальный код заведения, напр. 'kafe-dioskuria-suhum'
  name           text not null,                   -- название, напр. Кафе «Диоскурия»
  category       text not null,                   -- код категории (см. CHECK ниже)
  subcategory    text,                             -- подкатегория текстом (см. список ниже), можно NULL
  city           text not null,                   -- код города (см. CHECK ниже)
  address        text,                             -- адрес текстом
  phone          text,                             -- телефон, напр. +7 840 226-1234
  lat            double precision,                 -- широта (для карты), можно NULL
  lon            double precision,                 -- долгота (для карты), можно NULL
  rating         numeric(2,1) default 4.5,          -- рейтинг 3.5–5.0
  reviews_count  integer default 0,                 -- сколько отзывов (число)
  price_label    text,                              -- напр. '500–1200 ₽'
  hours          text,                              -- напр. 'Ежедневно, 09:00–23:00'
  status         text default 'open',               -- 'open' или 'closed'
  tags           text,                              -- теги через запятую: 'Терраса,Wi-Fi,Парковка'
  description    text,                              -- 1–3 предложения описания
  image_1        text,                              -- ссылка на фото №1 (или NULL)
  image_2        text,
  image_3        text,
  image_4        text,
  image_5        text,
  is_promoted    boolean default false,              -- продвигается ли (платное размещение)
  is_top         boolean default false,              -- тумблер: показывать в "Топ места" (категория + главная)
  is_hot         boolean default false,              -- тумблер: показывать в "Горячее"
  hot_label      text,                               -- бейдж для "Горячее", напр. '-20%', 'Хит', 'Новинка'
  is_discount    boolean default false,              -- тумблер: показывать в "Скидки"
  discount_label text,                               -- бейдж для "Скидки", напр. '-15%', 'Выгодно'
  created_at     timestamp with time zone default now()
);

-- Если таблица places уже была создана РАНЬШЕ (без этих колонок) — эти строки
-- безопасно добавят недостающие колонки к уже существующей таблице.
-- "IF NOT EXISTS" здесь означает "если такой колонки ещё нет".
alter table places add column if not exists subcategory text;
alter table places add column if not exists is_top boolean default false;
alter table places add column if not exists is_hot boolean default false;
alter table places add column if not exists hot_label text;
alter table places add column if not exists is_discount boolean default false;
alter table places add column if not exists discount_label text;

-- Защита от опечаток: Supabase не даст сохранить строку с неправильной
-- категорией/городом/статусом. Сначала удаляем старое правило (если было
-- запущено раньше, например со старым списком категорий), потом ставим
-- актуальное — так файл всегда приводит базу к правильному состоянию.
alter table places drop constraint if exists places_category_check;
alter table places add constraint places_category_check
  check (category in ('cafe','shop','taxi','health','tour','hotel','service','entertain','auto','education'));

alter table places drop constraint if exists places_city_check;
alter table places add constraint places_city_check
  check (city in ('sukhum','gagra','gudauta','novy-afon','pitsunda','ochamchyra','tkuarchal'));

alter table places drop constraint if exists places_status_check;
alter table places add constraint places_status_check
  check (status in ('open','closed'));

-- ТАБЛИЦА: reviews (настоящие отзывы посетителей сайта — заполняется САМА через форму на сайте,
-- сюда НЕ нужно руками вставлять выдуманные отзывы для 1200 заведений)
create table if not exists reviews (
  id          bigint generated always as identity primary key,
  place_id    text references places(id) on delete cascade,
  author_name text not null,
  rating      integer check (rating between 1 and 5),
  text        text,
  created_at  timestamp with time zone default now()
);

-- ============================================================
-- ЗАЩИТА НА УРОВНЕ СТРОК (RLS)
-- Если Supabase спросил "включить защиту?" при создании таблиц выше —
-- нужно было нажать "Включить" (Enable). Эти команды делают то же самое
-- руками и сразу приоткрывают только то, что реально нужно сайту:
--   - читать (SELECT) может кто угодно — иначе сайт ничего не покажет;
--   - добавлять/менять/удалять заведения (places) — может только владелец
--     проекта через SQL Editor / Table Editor (RLS их не блокирует);
--   - оставлять отзыв (INSERT в reviews) может кто угодно — это делает
--     форма "оставить отзыв" на сайте для обычных посетителей.
-- ============================================================
alter table places enable row level security;
alter table reviews enable row level security;

drop policy if exists "Публичное чтение заведений" on places;
create policy "Публичное чтение заведений" on places
  for select using (true);

drop policy if exists "Публичное чтение отзывов" on reviews;
create policy "Публичное чтение отзывов" on reviews
  for select using (true);

drop policy if exists "Посетитель может оставить отзыв" on reviews;
create policy "Посетитель может оставить отзыв" on reviews
  for insert with check (true);

-- ============================================================
-- БАЗОВЫЕ ПРАВА ДОСТУПА (обязательно, отдельно от RLS!)
-- RLS-политики выше говорят "какие СТРОКИ можно видеть", но перед этим
-- Postgres проверяет более простой вопрос — "может ли эта роль вообще
-- обращаться к таблице". Без этих GRANT сайт получает ошибку
-- "permission denied for table places", даже если RLS всё разрешает.
-- anon — это роль, под которой сайт стучится в базу обычным посетителем.
-- ============================================================
grant usage on schema public to anon, authenticated;
grant select on places to anon, authenticated;
grant select, insert on reviews to anon, authenticated;

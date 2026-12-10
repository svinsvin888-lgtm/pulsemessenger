-- Вставьте целиком в Supabase → SQL Editor → Run

create table profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text not null unique check (username ~ '^[a-z0-9_]{3,20}$'),
  display_name text check (char_length(display_name) <= 40),
  bio text check (char_length(bio) <= 200),
  created_at timestamptz not null default now()
);

create table messages (
  id bigserial primary key,
  sender uuid not null references profiles(id) on delete cascade,
  receiver uuid not null references profiles(id) on delete cascade,
  body text not null check (char_length(body) between 1 and 4000),
  created_at timestamptz not null default now()
);
create index on messages (sender, created_at desc);
create index on messages (receiver, created_at desc);

-- профиль создаётся автоматически при регистрации
create function handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into profiles (id, username, display_name)
  values (new.id, lower(new.raw_user_meta_data->>'username'), new.raw_user_meta_data->>'username');
  return new;
end $$;

create trigger on_auth_user_created
after insert on auth.users
for each row execute function handle_new_user();

-- проверка свободного юзернейма до регистрации
create function username_free(u text) returns boolean
language sql security definer set search_path = public as $$
  select not exists (select 1 from profiles where username = lower(u))
$$;
grant execute on function username_free(text) to anon, authenticated;

-- защита данных
alter table profiles enable row level security;
alter table messages enable row level security;

create policy "profiles: читают все вошедшие" on profiles
  for select to authenticated using (true);
create policy "profiles: правит только владелец" on profiles
  for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

create policy "messages: видят участники" on messages
  for select to authenticated using (sender = auth.uid() or receiver = auth.uid());
create policy "messages: пишут только от своего имени" on messages
  for insert to authenticated with check (sender = auth.uid());

-- сообщения в реальном времени
alter publication supabase_realtime add table messages;

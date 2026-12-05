-- practice 사이트용 Supabase 테이블
-- Supabase 대시보드 → SQL Editor → New query 에 전체를 붙여넣고 Run 하세요. 여러 번 실행해도 안전해요.

-- ============ 1. 아이마라 수조: 깨짐 상태 공유 ============
-- 행은 딱 하나(id = 1). 방문자는 읽기와 "부수기"만 할 수 있고, 복구는 주인만(대시보드에서) 할 수 있어요.
create table if not exists public.tank (
  id          int primary key default 1 check (id = 1),
  broken      boolean not null default false,
  round       int     not null default 0,       -- 복구할 때마다 1씩 올라가요 (깨지는 모양이 매번 달라져요)
  smashed_at  timestamptz
);
insert into public.tank (id) values (1) on conflict (id) do nothing;

alter table public.tank enable row level security;
drop policy if exists "tank: anyone can read" on public.tank;
create policy "tank: anyone can read" on public.tank for select using (true);
-- insert / update / delete 정책은 일부러 만들지 않아요 → 방문자가 테이블을 직접 바꿀 수 없어요.

-- 방문자가 부를 수 있는 유일한 쓰기: 깨기만 가능, 되살리기는 불가
create or replace function public.smash_tank()
returns public.tank
language sql
security definer
set search_path = public
as $$
  update public.tank
     set broken = true, smashed_at = now()
   where id = 1 and broken = false;
  select * from public.tank where id = 1;
$$;
revoke all on function public.smash_tank() from public;
grant execute on function public.smash_tank() to anon, authenticated;

-- 주인 전용 복구 (SQL Editor 에서만 실행. 방문자에게는 권한이 없어요)
create or replace function public.restore_tank()
returns public.tank
language sql
security definer
set search_path = public
as $$
  update public.tank set broken = false, round = round + 1, smashed_at = null where id = 1;
  select * from public.tank where id = 1;
$$;
revoke all on function public.restore_tank() from public, anon, authenticated;

-- ============ 2. 엔딩 크레딧: 탈출 랭킹 ============
create table if not exists public.escape_records (
  id             bigint generated always as identity primary key,
  nickname       text not null check (char_length(btrim(nickname)) between 1 and 12),
  ending         text not null check (ending in ('clean', 'bill', 'police')),
  remaining_sec  int  not null check (remaining_sec between 0 and 7200),
  hints          int  not null default 0 check (hints between 0 and 200),
  alarms         int  not null default 0 check (alarms between 0 and 50),
  damage         int  not null default 0 check (damage between 0 and 100000000),
  found_lounge   boolean not null default false,
  created_at     timestamptz not null default now()
);
create index if not exists escape_records_rank_idx
  on public.escape_records ((case ending when 'clean' then 0 when 'bill' then 1 else 2 end), remaining_sec desc);

alter table public.escape_records enable row level security;
drop policy if exists "records: anyone can read" on public.escape_records;
create policy "records: anyone can read" on public.escape_records for select using (true);
drop policy if exists "records: anyone can add" on public.escape_records;
create policy "records: anyone can add" on public.escape_records for insert with check (true);
-- 수정·삭제 정책 없음 → 올린 기록은 주인만(대시보드에서) 지울 수 있어요.

-- ============ 권한 (새 프로젝트는 자동으로 주지 않아서 직접 줘요. 실제로 무엇이 되는지는 위 RLS 정책이 정해요) ============
grant usage on schema public to anon, authenticated;
grant select on public.tank to anon, authenticated;
grant select, insert on public.escape_records to anon, authenticated;

-- ============ 3. 실시간 알림 켜기 (수조가 깨지면 모든 화면에 바로 반영) ============
do $$
begin
  if not exists (select 1 from pg_publication_tables
                 where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'tank') then
    alter publication supabase_realtime add table public.tank;
  end if;
end $$;

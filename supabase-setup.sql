-- ============================================================
-- 视频号排期日历 · Supabase 建库脚本
-- 用法：Supabase 控制台 → 左侧 SQL Editor → New query → 粘贴全部 → Run
-- 跑完后到「Project Settings → API」复制 Project URL 和 anon public key，
-- 填进 index.html 顶部的 CONFIG。
-- ============================================================

-- 成员表（只放实习生；「管理员」是看全部的视角，不是成员）
create table if not exists members (
  id                bigint generated always as identity primary key,
  name              text not null unique,
  role              text not null default '实习生',   -- 管理员 / 实习生
  default_prod_days int  not null default 4,          -- 默认制作天数（不含审后修改的 1 天）
  active            boolean not null default true,     -- 离职/流动改为 false，不删行
  created_at        timestamptz default now()
);

-- 视频表
create table if not exists videos (
  id            bigint generated always as identity primary key,
  title         text not null,                 -- 如「国内半年报 第二期」
  series        text not null,                 -- 系列名（国内半年报/香港半年报/商圈/杨博脚本…）
  account       text not null,                 -- 丽兹行 / 蓝玛
  publish_date  date,                          -- 可空！留空 = 进「待发布库」（已完成待排期）
  assignee      text,                          -- 负责人姓名，可空（未分配）
  status        text not null default '未开始',-- 未开始/制作中/待审核/修改中/已完成待发/已发布
  start_date    date,                          -- 手动覆盖；null = 自动倒推
  review_date   date,                          -- 手动覆盖；null = 自动
  promote       boolean not null default false,-- 需要推广 → 名称后标「推广」
  notes         text,
  updated_by    text,
  updated_at    timestamptz default now()
);

-- 开启 RLS，仅对这两张表放开匿名读写（内部工具，拿到链接即可读写；其余默认拒绝）
alter table members enable row level security;
alter table videos  enable row level security;

drop policy if exists anon_all_members on members;
drop policy if exists anon_all_videos  on videos;
create policy anon_all_members on members for all to anon using (true) with check (true);
create policy anon_all_videos  on videos  for all to anon using (true) with check (true);

-- 表级授权：RLS 管「行」，GRANT 管「表」，两者都要，否则 anon 会 42501 permission denied
grant usage on schema public to anon;
grant select, insert, update, delete on public.members to anon;
grant select, insert, update, delete on public.videos  to anon;
grant usage, select on all sequences in schema public to anon;

-- ---------- 种子数据 ----------
-- 成员：只放实习生（管理员=看全部的视角，无需建人）
insert into members (name, role, default_prod_days) values
  ('Boris','实习生',4),
  ('燕佳','实习生',4),
  ('汪雯','实习生',4),
  ('添正','实习生',4),
  ('Jessie','实习生',4)
on conflict (name) do nothing;

-- 已排期视频（进日历）。注意：香港半年报 = 蓝玛（蓝）；国内半年报 = 丽兹行（紫）
insert into videos (title, series, account, publish_date, assignee, status, promote) values
  ('国内半年报 第二期','国内半年报','丽兹行','2026-07-25', null,   '未开始', false),
  ('香港半年报 第一期','香港半年报','蓝玛',  '2026-07-25', '燕佳', '制作中', false),
  ('国内半年报 第三期','国内半年报','丽兹行','2026-08-07', null,   '未开始', false),
  ('香港半年报 第二期','香港半年报','蓝玛',  '2026-08-08', null,   '未开始', false);

-- 已完成 · 待发布（publish_date 留空 → 进「待发布库」；账号暂记丽兹行，页面上可改）
insert into videos (title, series, account, publish_date, assignee, status, promote) values
  ('新天地商圈','商圈',   '丽兹行', null, null, '已完成待发', true),
  ('朝阳商圈',  '商圈',   '丽兹行', null, null, '已完成待发', false),
  ('杨博 第二期','杨博脚本','丽兹行', null, null, '已完成待发', false);

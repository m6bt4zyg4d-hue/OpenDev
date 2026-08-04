-- Media Supabase schema
create extension if not exists "pgcrypto";
create extension if not exists "uuid-ossp";
create extension if not exists "citext";

create type app_role as enum ('owner', 'admin', 'moderator', 'helper', 'partner_manager', 'support', 'user');
create type visibility as enum ('public', 'followers', 'private');
create type post_type as enum ('text', 'image', 'video', 'mixed', 'quote');
create type media_type as enum ('image', 'video', 'audio');
create type moderation_status as enum ('pending', 'approved', 'rejected', 'escalated');
create type report_status as enum ('open', 'reviewing', 'resolved', 'dismissed');
create type ticket_status as enum ('open', 'pending', 'resolved', 'closed');
create type conversation_member_role as enum ('owner', 'member');
create type notification_type as enum ('like', 'comment', 'follow', 'repost', 'mention', 'message', 'system', 'moderation');
create type live_status as enum ('scheduled', 'live', 'ended');
create type appeal_status as enum ('open', 'accepted', 'rejected');

create table public.users (
  id uuid primary key references auth.users(id) on delete cascade,
  email text unique not null,
  role app_role not null default 'user',
  is_active boolean not null default true,
  last_seen_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.profiles (
  id uuid primary key references public.users(id) on delete cascade,
  username citext unique not null,
  display_name text not null,
  avatar_url text,
  banner_url text,
  bio text,
  verified boolean not null default false,
  location text,
  website text,
  followers_count integer not null default 0,
  following_count integer not null default 0,
  posts_count integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint username_format check (username ~* '^[a-z0-9_]{3,30}$')
);

create table public.media (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.users(id) on delete cascade,
  storage_path text not null,
  url text not null,
  media_type media_type not null,
  alt_text text,
  width integer,
  height integer,
  duration_seconds numeric,
  blurhash text,
  created_at timestamptz not null default now()
);

create table public.posts (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references public.profiles(id) on delete cascade,
  body text not null default '',
  post_type post_type not null default 'text',
  visibility visibility not null default 'public',
  quote_post_id uuid references public.posts(id) on delete set null,
  moderation_status moderation_status not null default 'pending',
  like_count integer not null default 0,
  comment_count integer not null default 0,
  repost_count integer not null default 0,
  bookmark_count integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.post_media (
  post_id uuid references public.posts(id) on delete cascade,
  media_id uuid references public.media(id) on delete cascade,
  position integer not null default 0,
  primary key (post_id, media_id)
);

create table public.comments (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.posts(id) on delete cascade,
  author_id uuid not null references public.profiles(id) on delete cascade,
  parent_comment_id uuid references public.comments(id) on delete cascade,
  body text not null,
  moderation_status moderation_status not null default 'pending',
  like_count integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.likes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  post_id uuid references public.posts(id) on delete cascade,
  comment_id uuid references public.comments(id) on delete cascade,
  created_at timestamptz not null default now(),
  constraint likes_one_target check ((post_id is not null)::int + (comment_id is not null)::int = 1)
);
create unique index likes_user_post_unique on public.likes (user_id, post_id) where post_id is not null;
create unique index likes_user_comment_unique on public.likes (user_id, comment_id) where comment_id is not null;

create table public.reposts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  post_id uuid not null references public.posts(id) on delete cascade,
  quote_post_id uuid references public.posts(id) on delete set null,
  created_at timestamptz not null default now(),
  unique (user_id, post_id)
);

create table public.bookmarks (
  user_id uuid references public.profiles(id) on delete cascade,
  post_id uuid references public.posts(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, post_id)
);

create table public.follows (
  follower_id uuid references public.profiles(id) on delete cascade,
  following_id uuid references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (follower_id, following_id),
  constraint no_self_follow check (follower_id <> following_id)
);

create table public.stories (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references public.profiles(id) on delete cascade,
  media_id uuid not null references public.media(id) on delete cascade,
  caption text,
  moderation_status moderation_status not null default 'pending',
  expires_at timestamptz not null default (now() + interval '24 hours'),
  created_at timestamptz not null default now()
);

create table public.story_views (
  story_id uuid references public.stories(id) on delete cascade,
  viewer_id uuid references public.profiles(id) on delete cascade,
  viewed_at timestamptz not null default now(),
  primary key (story_id, viewer_id)
);

create table public.live_streams (
  id uuid primary key default gen_random_uuid(),
  host_id uuid not null references public.profiles(id) on delete cascade,
  title text not null,
  status live_status not null default 'scheduled',
  ingest_url text,
  playback_url text,
  viewer_count integer not null default 0,
  started_at timestamptz,
  ended_at timestamptz,
  moderation_status moderation_status not null default 'pending',
  created_at timestamptz not null default now()
);

create table public.conversations (
  id uuid primary key default gen_random_uuid(),
  title text,
  is_group boolean not null default false,
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.conversation_members (
  conversation_id uuid references public.conversations(id) on delete cascade,
  user_id uuid references public.profiles(id) on delete cascade,
  role conversation_member_role not null default 'member',
  last_read_at timestamptz,
  typing_at timestamptz,
  joined_at timestamptz not null default now(),
  primary key (conversation_id, user_id)
);

create table public.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  sender_id uuid not null references public.profiles(id) on delete cascade,
  body text not null default '',
  moderation_status moderation_status not null default 'pending',
  created_at timestamptz not null default now(),
  edited_at timestamptz
);

create table public.message_media (
  message_id uuid references public.messages(id) on delete cascade,
  media_id uuid references public.media(id) on delete cascade,
  primary key (message_id, media_id)
);

create table public.message_reads (
  message_id uuid references public.messages(id) on delete cascade,
  user_id uuid references public.profiles(id) on delete cascade,
  read_at timestamptz not null default now(),
  primary key (message_id, user_id)
);

create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  actor_id uuid references public.profiles(id) on delete set null,
  type notification_type not null,
  title text not null,
  body text not null,
  data jsonb not null default '{}'::jsonb,
  email_sent_at timestamptz,
  push_sent_at timestamptz,
  read_at timestamptz,
  created_at timestamptz not null default now()
);


create table public.device_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  provider text not null check (provider in ('expo','apns','fcm')),
  token text not null,
  platform text check (platform in ('ios','android','web')),
  created_at timestamptz not null default now(),
  last_used_at timestamptz,
  unique (provider, token)
);

create table public.reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references public.profiles(id) on delete cascade,
  target_type text not null check (target_type in ('post','comment','story','message','user','live_stream')),
  target_id uuid not null,
  reason text not null,
  details text,
  status report_status not null default 'open',
  created_at timestamptz not null default now(),
  resolved_at timestamptz
);

create table public.support_tickets (
  id uuid primary key default gen_random_uuid(),
  requester_id uuid not null references public.profiles(id) on delete cascade,
  assignee_id uuid references public.profiles(id) on delete set null,
  subject text not null,
  message text not null,
  status ticket_status not null default 'open',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);


create table public.support_ticket_messages (
  id uuid primary key default gen_random_uuid(),
  ticket_id uuid not null references public.support_tickets(id) on delete cascade,
  sender_id uuid not null references public.profiles(id) on delete cascade,
  body text not null,
  internal_note boolean not null default false,
  created_at timestamptz not null default now()
);

create table public.moderation_queue (
  id uuid primary key default gen_random_uuid(),
  target_type text not null check (target_type in ('post','comment','story','message','user','live_stream','live_chat')),
  target_id uuid not null,
  status moderation_status not null default 'pending',
  ai_score numeric check (ai_score between 0 and 1),
  ai_reason text,
  assigned_to uuid references public.profiles(id) on delete set null,
  report_id uuid references public.reports(id) on delete set null,
  created_at timestamptz not null default now(),
  reviewed_at timestamptz
);

create table public.admin_actions (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid not null references public.profiles(id) on delete cascade,
  action text not null,
  target_type text not null,
  target_id uuid,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create table public.bans (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  banned_by uuid references public.profiles(id) on delete set null,
  reason text not null,
  starts_at timestamptz not null default now(),
  ends_at timestamptz,
  revoked_at timestamptz,
  created_at timestamptz not null default now()
);

create table public.appeals (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  moderation_queue_id uuid references public.moderation_queue(id) on delete set null,
  ban_id uuid references public.bans(id) on delete set null,
  reason text not null,
  status appeal_status not null default 'open',
  reviewed_by uuid references public.profiles(id) on delete set null,
  reviewed_at timestamptz,
  created_at timestamptz not null default now()
);

create table public.blocks (
  blocker_id uuid references public.profiles(id) on delete cascade,
  blocked_id uuid references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  constraint no_self_block check (blocker_id <> blocked_id)
);

create table public.mutes (
  muter_id uuid references public.profiles(id) on delete cascade,
  muted_id uuid references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (muter_id, muted_id),
  constraint no_self_mute check (muter_id <> muted_id)
);

create materialized view public.trending_hashtags as
select lower(match[1]) as tag, count(*) as uses
from public.posts, regexp_matches(body, '#([A-Za-z0-9_]+)', 'g') as match
group by lower(match[1])
order by uses desc;


create view public.post_feed as
select
  p.id,
  p.author_id,
  p.body,
  p.post_type,
  p.visibility,
  p.quote_post_id,
  p.moderation_status,
  p.like_count,
  p.comment_count,
  p.repost_count,
  p.bookmark_count,
  p.created_at,
  pr.username,
  pr.display_name,
  pr.avatar_url,
  pr.banner_url,
  pr.bio,
  pr.verified,
  pr.followers_count,
  pr.following_count,
  pr.posts_count,
  coalesce(jsonb_agg(jsonb_build_object('id', m.id, 'ownerId', m.owner_id, 'url', m.url, 'type', m.media_type, 'altText', m.alt_text, 'width', m.width, 'height', m.height, 'durationSeconds', m.duration_seconds) order by pm.position) filter (where m.id is not null), '[]'::jsonb) as media
from public.posts p
join public.profiles pr on pr.id = p.author_id
left join public.post_media pm on pm.post_id = p.id
left join public.media m on m.id = pm.media_id
group by p.id, pr.id;


create view public.bookmark_feed as
select pf.*, b.user_id as bookmarked_by, b.created_at as bookmarked_at
from public.bookmarks b
join public.post_feed pf on pf.id = b.post_id
where b.user_id = auth.uid();

create view public.story_feed as
select
  s.id,
  s.author_id,
  s.caption,
  s.moderation_status,
  s.expires_at,
  s.created_at,
  pr.username,
  pr.display_name,
  pr.avatar_url,
  pr.banner_url,
  pr.bio,
  pr.verified,
  pr.followers_count,
  pr.following_count,
  pr.posts_count,
  jsonb_build_object('id', m.id, 'ownerId', m.owner_id, 'url', m.url, 'type', m.media_type, 'altText', m.alt_text, 'width', m.width, 'height', m.height, 'durationSeconds', m.duration_seconds) as media,
  exists (select 1 from public.story_views sv where sv.story_id = s.id and sv.viewer_id = auth.uid()) as viewed
from public.stories s
join public.profiles pr on pr.id = s.author_id
join public.media m on m.id = s.media_id;

create view public.conversation_list as
select
  c.id,
  c.title,
  c.is_group,
  c.created_by,
  c.created_at,
  c.updated_at,
  coalesce(jsonb_agg(distinct jsonb_build_object('id', p.id, 'username', p.username, 'displayName', p.display_name, 'avatarUrl', p.avatar_url, 'verified', p.verified, 'followersCount', p.followers_count, 'followingCount', p.following_count, 'postsCount', p.posts_count)) filter (where p.id is not null), '[]'::jsonb) as participants,
  greatest(0, count(m.id) filter (where m.created_at > coalesce(me.last_read_at, 'epoch'::timestamptz) and m.sender_id <> auth.uid()))::int as unread_count,
  (select jsonb_build_object('id', lm.id, 'conversationId', lm.conversation_id, 'body', lm.body, 'createdAt', lm.created_at, 'readBy', '[]'::jsonb) from public.messages lm where lm.conversation_id = c.id order by lm.created_at desc limit 1) as last_message
from public.conversations c
join public.conversation_members me on me.conversation_id = c.id and me.user_id = auth.uid()
join public.conversation_members cm on cm.conversation_id = c.id
join public.profiles p on p.id = cm.user_id
left join public.messages m on m.conversation_id = c.id
group by c.id, me.last_read_at;

create or replace function public.handle_new_auth_user() returns trigger language plpgsql security definer set search_path = public as $$
declare
  desired_username text;
  desired_display_name text;
begin
  desired_username := coalesce(nullif(new.raw_user_meta_data->>'username', ''), 'user_' || substr(new.id::text, 1, 8));
  desired_display_name := coalesce(nullif(new.raw_user_meta_data->>'display_name', ''), split_part(new.email, '@', 1), desired_username);
  insert into public.users (id, email) values (new.id, new.email) on conflict (id) do nothing;
  insert into public.profiles (id, username, display_name)
  values (new.id, lower(regexp_replace(desired_username, '[^a-zA-Z0-9_]', '', 'g')), desired_display_name)
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users for each row execute function public.handle_new_auth_user();

create or replace function public.refresh_follow_counts() returns trigger language plpgsql as $$
begin
  update public.profiles p set
    followers_count = (select count(*) from public.follows f where f.following_id = p.id),
    following_count = (select count(*) from public.follows f where f.follower_id = p.id)
  where p.id in (coalesce(new.follower_id, old.follower_id), coalesce(new.following_id, old.following_id));
  return coalesce(new, old);
end;
$$;

create or replace function public.refresh_profile_post_count() returns trigger language plpgsql as $$
begin
  update public.profiles p set posts_count = (select count(*) from public.posts po where po.author_id = p.id)
  where p.id = coalesce(new.author_id, old.author_id);
  return coalesce(new, old);
end;
$$;

create or replace function public.refresh_post_counts() returns trigger language plpgsql as $$
declare affected_post uuid;
begin
  affected_post := coalesce(new.post_id, old.post_id);
  if affected_post is not null then
    update public.posts p set
      like_count = (select count(*) from public.likes l where l.post_id = p.id),
      comment_count = (select count(*) from public.comments c where c.post_id = p.id),
      repost_count = (select count(*) from public.reposts r where r.post_id = p.id),
      bookmark_count = (select count(*) from public.bookmarks b where b.post_id = p.id)
    where p.id = affected_post;
  end if;
  return coalesce(new, old);
end;
$$;

create trigger follows_refresh_counts after insert or delete on public.follows for each row execute function public.refresh_follow_counts();
create trigger posts_refresh_profile_counts after insert or delete on public.posts for each row execute function public.refresh_profile_post_count();
create trigger likes_refresh_post_counts after insert or delete on public.likes for each row execute function public.refresh_post_counts();
create trigger comments_refresh_post_counts after insert or delete on public.comments for each row execute function public.refresh_post_counts();
create trigger reposts_refresh_post_counts after insert or delete on public.reposts for each row execute function public.refresh_post_counts();
create trigger bookmarks_refresh_post_counts after insert or delete on public.bookmarks for each row execute function public.refresh_post_counts();

create or replace function public.is_staff() returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.users where id = auth.uid() and role in ('owner','admin','moderator','support'));
$$;

create or replace function public.perform_admin_action(action_name text, target_type text, target_id uuid, metadata jsonb default '{}'::jsonb) returns uuid language plpgsql security definer as $$
declare action_id uuid;
begin
  if not public.is_staff() then
    raise exception 'Only staff can perform admin actions';
  end if;
  insert into public.admin_actions (actor_id, action, target_type, target_id, metadata)
  values (auth.uid(), action_name, target_type, target_id, metadata)
  returning id into action_id;
  if action_name = 'remove_content' and target_type = 'post' then
    update public.posts set moderation_status = 'rejected' where id = target_id;
  elsif action_name = 'ban_user' and target_type = 'user' then
    insert into public.bans (user_id, banned_by, reason) values (target_id, auth.uid(), coalesce(metadata->>'reason', 'Admin ban'));
  elsif action_name = 'suspend_user' and target_type = 'user' then
    update public.users set is_active = false where id = target_id;
  end if;
  return action_id;
end;
$$;

create index posts_author_created_idx on public.posts (author_id, created_at desc);
create index posts_visibility_created_idx on public.posts (visibility, created_at desc);
create index comments_post_created_idx on public.comments (post_id, created_at desc);
create index stories_author_expires_idx on public.stories (author_id, expires_at desc);
create index messages_conversation_created_idx on public.messages (conversation_id, created_at desc);
create index notifications_user_created_idx on public.notifications (user_id, created_at desc);
create index moderation_status_created_idx on public.moderation_queue (status, created_at desc);
create index reports_status_created_idx on public.reports (status, created_at desc);
create index follows_following_idx on public.follows (following_id, created_at desc);
create index device_tokens_user_idx on public.device_tokens (user_id);
create index support_ticket_messages_ticket_idx on public.support_ticket_messages (ticket_id, created_at);

create or replace function public.touch_updated_at() returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger users_touch_updated before update on public.users for each row execute function public.touch_updated_at();
create trigger profiles_touch_updated before update on public.profiles for each row execute function public.touch_updated_at();
create trigger posts_touch_updated before update on public.posts for each row execute function public.touch_updated_at();
create trigger comments_touch_updated before update on public.comments for each row execute function public.touch_updated_at();
create trigger support_touch_updated before update on public.support_tickets for each row execute function public.touch_updated_at();

alter table public.users enable row level security;
alter table public.profiles enable row level security;
alter table public.media enable row level security;
alter table public.posts enable row level security;
alter table public.post_media enable row level security;
alter table public.comments enable row level security;
alter table public.likes enable row level security;
alter table public.reposts enable row level security;
alter table public.bookmarks enable row level security;
alter table public.follows enable row level security;
alter table public.stories enable row level security;
alter table public.story_views enable row level security;
alter table public.live_streams enable row level security;
alter table public.conversations enable row level security;
alter table public.conversation_members enable row level security;
alter table public.messages enable row level security;
alter table public.message_media enable row level security;
alter table public.message_reads enable row level security;
alter table public.notifications enable row level security;
alter table public.device_tokens enable row level security;
alter table public.reports enable row level security;
alter table public.support_tickets enable row level security;
alter table public.support_ticket_messages enable row level security;
alter table public.moderation_queue enable row level security;
alter table public.admin_actions enable row level security;
alter table public.bans enable row level security;
alter table public.appeals enable row level security;
alter table public.blocks enable row level security;
alter table public.mutes enable row level security;

create policy "Users read own auth row" on public.users for select using (id = auth.uid() or public.is_staff());
create policy "Users update own active metadata" on public.users for update using (id = auth.uid() or public.is_staff());
create policy "Public profiles are readable" on public.profiles for select using (true);
create policy "Users can update own profile" on public.profiles for update using (id = auth.uid());
create policy "Public posts are readable" on public.posts for select using (visibility = 'public' or author_id = auth.uid() or public.is_staff());
create policy "Users create own posts" on public.posts for insert with check (author_id = auth.uid());
create policy "Users update own posts" on public.posts for update using (author_id = auth.uid());
create policy "Active stories are readable" on public.stories for select using (expires_at > now() or author_id = auth.uid() or public.is_staff());
create policy "Users create own stories" on public.stories for insert with check (author_id = auth.uid());
create policy "Conversation members read conversations" on public.conversation_members for select using (user_id = auth.uid() or public.is_staff());
create policy "Conversation members read messages" on public.messages for select using (exists (select 1 from public.conversation_members cm where cm.conversation_id = messages.conversation_id and cm.user_id = auth.uid()) or public.is_staff());
create policy "Conversation members send messages" on public.messages for insert with check (sender_id = auth.uid() and exists (select 1 from public.conversation_members cm where cm.conversation_id = messages.conversation_id and cm.user_id = auth.uid()));
create policy "Users read own notifications" on public.notifications for select using (user_id = auth.uid());
create policy "Users create reports" on public.reports for insert with check (reporter_id = auth.uid());
create policy "Users read own reports" on public.reports for select using (reporter_id = auth.uid() or public.is_staff());
create policy "Users create support tickets" on public.support_tickets for insert with check (requester_id = auth.uid());
create policy "Users and support read tickets" on public.support_tickets for select using (requester_id = auth.uid() or public.is_staff());
create policy "Staff manage moderation" on public.moderation_queue for all using (public.is_staff()) with check (public.is_staff());
create policy "Staff manage admin actions" on public.admin_actions for all using (public.is_staff()) with check (public.is_staff());
create policy "Users read own appeals" on public.appeals for select using (user_id = auth.uid() or public.is_staff());
create policy "Users create own appeals" on public.appeals for insert with check (user_id = auth.uid());


create policy "Users manage own media" on public.media for all using (owner_id = auth.uid() or public.is_staff()) with check (owner_id = auth.uid() or public.is_staff());
create policy "Public post media readable" on public.post_media for select using (true);
create policy "Users manage own comments" on public.comments for all using (author_id = auth.uid() or public.is_staff()) with check (author_id = auth.uid() or public.is_staff());
create policy "Users manage own likes" on public.likes for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "Users manage own reposts" on public.reposts for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "Users manage own bookmarks" on public.bookmarks for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "Users manage own follows" on public.follows for all using (follower_id = auth.uid()) with check (follower_id = auth.uid());
create policy "Users manage own story views" on public.story_views for all using (viewer_id = auth.uid()) with check (viewer_id = auth.uid());
create policy "Live streams are readable" on public.live_streams for select using (status = 'live' or host_id = auth.uid() or public.is_staff());
create policy "Hosts manage own streams" on public.live_streams for all using (host_id = auth.uid() or public.is_staff()) with check (host_id = auth.uid() or public.is_staff());
create policy "Users manage own device tokens" on public.device_tokens for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "Ticket participants read messages" on public.support_ticket_messages for select using (exists (select 1 from public.support_tickets st where st.id = support_ticket_messages.ticket_id and (st.requester_id = auth.uid() or public.is_staff())));
create policy "Ticket participants create messages" on public.support_ticket_messages for insert with check (sender_id = auth.uid() and exists (select 1 from public.support_tickets st where st.id = support_ticket_messages.ticket_id and (st.requester_id = auth.uid() or public.is_staff())));
create policy "Users manage blocks" on public.blocks for all using (blocker_id = auth.uid()) with check (blocker_id = auth.uid());
create policy "Users manage mutes" on public.mutes for all using (muter_id = auth.uid()) with check (muter_id = auth.uid());

insert into public.media (id, owner_id, storage_path, url, media_type, alt_text)
select '00000000-0000-0000-0000-000000000101', id, 'seed/banner.jpg', 'https://images.unsplash.com/photo-1519608487953-e999c86e7455?w=1200', 'image', 'Demo banner'
from public.profiles
where username = 'mediafounder'
on conflict do nothing;

-- Production hardening additions from post-merge audit.
create type ad_status as enum ('draft', 'active', 'paused', 'ended');

create table public.sponsored_posts (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.posts(id) on delete cascade,
  sponsor_name text not null,
  status ad_status not null default 'draft',
  starts_at timestamptz not null default now(),
  ends_at timestamptz,
  pinned boolean not null default false,
  budget_cents integer not null default 0 check (budget_cents >= 0),
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create view public.following_feed as
select pf.*
from public.post_feed pf
join public.follows f on f.following_id = pf.author_id and f.follower_id = auth.uid()
where pf.visibility = 'public';

create view public.promoted_feed as
select pf.*, sp.id as sponsored_post_id, sp.sponsor_name, sp.pinned
from public.sponsored_posts sp
join public.post_feed pf on pf.id = sp.post_id
where sp.status = 'active'
  and sp.starts_at <= now()
  and (sp.ends_at is null or sp.ends_at > now());

create or replace function public.get_admin_dashboard_metrics()
returns table(open_reports bigint, active_bans bigint, pending_moderation bigint, active_ads bigint)
language sql security definer set search_path = public as $$
  select
    (select count(*) from public.reports where status in ('open','reviewing')) as open_reports,
    (select count(*) from public.bans where revoked_at is null and (ends_at is null or ends_at > now())) as active_bans,
    (select count(*) from public.moderation_queue where status in ('pending','escalated')) as pending_moderation,
    (select count(*) from public.sponsored_posts where status = 'active' and starts_at <= now() and (ends_at is null or ends_at > now())) as active_ads
  where public.is_staff();
$$;

create or replace function public.heuristic_moderation_score(content text)
returns numeric language sql immutable as $$
  select case
    when content ~* '(child sexual|terrorist|kill yourself|nazi|racial slur)' then 0.98
    when content ~* '(nsfw|nude|porn|hate|scam|spam|abuse|harass)' then 0.86
    when length(content) > 0 then 0.08
    else 0.01
  end;
$$;

create or replace function public.enqueue_text_moderation()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  score numeric;
  target text;
begin
  target := tg_table_name;
  score := public.heuristic_moderation_score(new.body);
  insert into public.moderation_queue (target_type, target_id, status, ai_score, ai_reason)
  values (
    case when target = 'posts' then 'post' else 'comment' end,
    new.id,
    case when score >= 0.8 then 'escalated'::moderation_status else 'approved'::moderation_status end,
    score,
    case when score >= 0.8 then 'Automated moderation flagged possible spam, NSFW, hate, harassment, or self-harm content.' else 'Automated moderation found low risk.' end
  );
  new.moderation_status := case when score >= 0.8 then 'escalated'::moderation_status else 'approved'::moderation_status end;
  return new;
end;
$$;

drop trigger if exists posts_enqueue_text_moderation on public.posts;
create trigger posts_enqueue_text_moderation before insert or update of body on public.posts for each row execute function public.enqueue_text_moderation();
drop trigger if exists comments_enqueue_text_moderation on public.comments;
create trigger comments_enqueue_text_moderation before insert or update of body on public.comments for each row execute function public.enqueue_text_moderation();

create trigger sponsored_posts_touch_updated before update on public.sponsored_posts for each row execute function public.touch_updated_at();
create index sponsored_posts_status_window_idx on public.sponsored_posts (status, starts_at, ends_at);
create index sponsored_posts_pinned_idx on public.sponsored_posts (pinned) where pinned;

alter table public.sponsored_posts enable row level security;
create policy "Active sponsored posts are readable" on public.sponsored_posts for select using (status = 'active' or public.is_staff());
create policy "Staff manage sponsored posts" on public.sponsored_posts for all using (public.is_staff()) with check (public.is_staff());
create policy "Users delete own posts" on public.posts for delete using (author_id = auth.uid() or public.is_staff());
create policy "Users link own post media" on public.post_media for insert with check (exists (select 1 from public.posts p where p.id = post_id and p.author_id = auth.uid()));
create policy "Users manage own post media" on public.post_media for delete using (exists (select 1 from public.posts p where p.id = post_id and p.author_id = auth.uid()));
create policy "Conversation creators create conversations" on public.conversations for insert with check (created_by = auth.uid());
create policy "Conversation members read conversation rows" on public.conversations for select using (exists (select 1 from public.conversation_members cm where cm.conversation_id = id and cm.user_id = auth.uid()) or public.is_staff());
create policy "Conversation creators add members" on public.conversation_members for insert with check (exists (select 1 from public.conversations c where c.id = conversation_id and c.created_by = auth.uid()) or user_id = auth.uid());

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('media', 'media', true, 104857600, array['image/jpeg','image/png','image/webp','image/gif','video/mp4','video/webm','video/quicktime'])
on conflict (id) do update set public = excluded.public, file_size_limit = excluded.file_size_limit, allowed_mime_types = excluded.allowed_mime_types;

create policy "Media files are publicly readable" on storage.objects for select using (bucket_id = 'media');
create policy "Users upload own media files" on storage.objects for insert with check (bucket_id = 'media' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "Users update own media files" on storage.objects for update using (bucket_id = 'media' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "Users delete own media files" on storage.objects for delete using (bucket_id = 'media' and (storage.foldername(name))[1] = auth.uid()::text);

create or replace view public.post_feed with (security_invoker = true) as
select
  p.id,
  p.author_id,
  p.body,
  p.post_type,
  p.visibility,
  p.quote_post_id,
  p.moderation_status,
  p.like_count,
  p.comment_count,
  p.repost_count,
  p.bookmark_count,
  p.created_at,
  pr.username,
  pr.display_name,
  pr.avatar_url,
  pr.banner_url,
  pr.bio,
  pr.verified,
  pr.followers_count,
  pr.following_count,
  pr.posts_count,
  coalesce(jsonb_agg(jsonb_build_object('id', m.id, 'ownerId', m.owner_id, 'url', m.url, 'type', m.media_type, 'altText', m.alt_text, 'width', m.width, 'height', m.height, 'durationSeconds', m.duration_seconds) order by pm.position) filter (where m.id is not null), '[]'::jsonb) as media
from public.posts p
join public.profiles pr on pr.id = p.author_id
left join public.post_media pm on pm.post_id = p.id
left join public.media m on m.id = pm.media_id
where p.moderation_status in ('approved','pending')
group by p.id, pr.id;

create or replace view public.bookmark_feed with (security_invoker = true) as
select pf.*, b.user_id as bookmarked_by, b.created_at as bookmarked_at
from public.bookmarks b
join public.post_feed pf on pf.id = b.post_id
where b.user_id = auth.uid();

create or replace view public.story_feed with (security_invoker = true) as
select
  s.id,
  s.author_id,
  s.caption,
  s.moderation_status,
  s.expires_at,
  s.created_at,
  pr.username,
  pr.display_name,
  pr.avatar_url,
  pr.banner_url,
  pr.bio,
  pr.verified,
  pr.followers_count,
  pr.following_count,
  pr.posts_count,
  jsonb_build_object('id', m.id, 'ownerId', m.owner_id, 'url', m.url, 'type', m.media_type, 'altText', m.alt_text, 'width', m.width, 'height', m.height, 'durationSeconds', m.duration_seconds) as media,
  exists (select 1 from public.story_views sv where sv.story_id = s.id and sv.viewer_id = auth.uid()) as viewed
from public.stories s
join public.profiles pr on pr.id = s.author_id
join public.media m on m.id = s.media_id
where s.moderation_status in ('approved','pending');

create or replace view public.conversation_list with (security_invoker = true) as
select
  c.id,
  c.title,
  c.is_group,
  c.created_by,
  c.created_at,
  c.updated_at,
  coalesce(jsonb_agg(distinct jsonb_build_object('id', p.id, 'username', p.username, 'displayName', p.display_name, 'avatarUrl', p.avatar_url, 'verified', p.verified, 'followersCount', p.followers_count, 'followingCount', p.following_count, 'postsCount', p.posts_count)) filter (where p.id is not null), '[]'::jsonb) as participants,
  greatest(0, count(m.id) filter (where m.created_at > coalesce(me.last_read_at, 'epoch'::timestamptz) and m.sender_id <> auth.uid()))::int as unread_count,
  (select jsonb_build_object('id', lm.id, 'conversationId', lm.conversation_id, 'body', lm.body, 'createdAt', lm.created_at, 'readBy', '[]'::jsonb) from public.messages lm where lm.conversation_id = c.id order by lm.created_at desc limit 1) as last_message
from public.conversations c
join public.conversation_members me on me.conversation_id = c.id and me.user_id = auth.uid()
join public.conversation_members cm on cm.conversation_id = c.id
join public.profiles p on p.id = cm.user_id
left join public.messages m on m.conversation_id = c.id
group by c.id, me.last_read_at;

-- GuildList.gg discovery platform schema
create type guild_listing_type as enum ('discord_server', 'discord_bot', 'creator', 'streamer', 'partner');
create type guild_subscription_plan as enum ('guildlist_premium_monthly', 'guildlist_premium_yearly');
create type guild_subscription_status as enum ('active', 'trialing', 'past_due', 'canceled', 'unpaid');

create table public.guild_categories (
  id uuid primary key default gen_random_uuid(),
  name text unique not null,
  slug citext unique not null,
  description text,
  created_at timestamptz not null default now()
);

create table public.guild_listings (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles(id) on delete cascade,
  listing_type guild_listing_type not null,
  name text not null,
  slug citext unique not null,
  logo_url text,
  banner_url text,
  description text not null,
  invite_url text,
  website_url text,
  support_server_url text,
  commands text[] not null default '{}',
  platform_links jsonb not null default '{}'::jsonb,
  tags text[] not null default '{}',
  member_count integer,
  verified boolean not null default false,
  partner_approved boolean not null default false,
  upvotes integer not null default 0,
  downvotes integer not null default 0,
  review_count integer not null default 0,
  rating_average numeric(3,2) not null default 0,
  activity_score numeric(8,2) not null default 0,
  quality_score numeric(8,2) not null default 0,
  moderation_status moderation_status not null default 'pending',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint guild_listing_slug_format check (slug ~* '^[a-z0-9-]{3,80}$')
);

create table public.guild_listing_categories (
  listing_id uuid references public.guild_listings(id) on delete cascade,
  category_id uuid references public.guild_categories(id) on delete cascade,
  primary key (listing_id, category_id)
);

create table public.guild_listing_votes (
  listing_id uuid references public.guild_listings(id) on delete cascade,
  voter_id uuid references public.profiles(id) on delete cascade,
  value smallint not null check (value in (-1, 1)),
  created_at timestamptz not null default now(),
  primary key (listing_id, voter_id)
);

create table public.guild_listing_reviews (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null references public.guild_listings(id) on delete cascade,
  reviewer_id uuid not null references public.profiles(id) on delete cascade,
  rating smallint not null check (rating between 1 and 5),
  body text not null,
  moderation_status moderation_status not null default 'pending',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (listing_id, reviewer_id)
);

create table public.guild_favorite_listings (
  listing_id uuid references public.guild_listings(id) on delete cascade,
  user_id uuid references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (listing_id, user_id)
);

create table public.guild_profile_badges (
  profile_id uuid references public.profiles(id) on delete cascade,
  badge text not null check (badge in ('verified_user','creator','developer','streamer','partner','premium')),
  awarded_by uuid references public.profiles(id) on delete set null,
  awarded_at timestamptz not null default now(),
  primary key (profile_id, badge)
);

create table public.guild_subscriptions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  plan guild_subscription_plan not null,
  stripe_customer_id text not null,
  stripe_subscription_id text unique not null,
  status guild_subscription_status not null,
  current_period_end timestamptz not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.guild_payments (
  id uuid primary key default gen_random_uuid(),
  subscription_id uuid references public.guild_subscriptions(id) on delete set null,
  stripe_payment_intent_id text unique,
  amount_cents integer not null,
  currency text not null default 'usd',
  status text not null,
  created_at timestamptz not null default now()
);

alter table public.guild_categories enable row level security;
alter table public.guild_listings enable row level security;
alter table public.guild_listing_votes enable row level security;
alter table public.guild_listing_reviews enable row level security;
alter table public.guild_favorite_listings enable row level security;
alter table public.guild_profile_badges enable row level security;
alter table public.guild_subscriptions enable row level security;
alter table public.guild_payments enable row level security;

create policy guild_listings_public_read on public.guild_listings for select using (moderation_status = 'approved' or owner_id = auth.uid());
create policy guild_owner_subscription_read on public.guild_subscriptions for select using (user_id = auth.uid() or exists (select 1 from public.users u where u.id = auth.uid() and u.role = 'owner'));
create policy guild_owner_payment_read on public.guild_payments for select using (exists (select 1 from public.users u where u.id = auth.uid() and u.role = 'owner'));

create table if not exists public.shared_world_snapshots (
  code_hash text primary key
    check (code_hash ~ '^[0-9a-f]{64}$'),
  version smallint not null default 1
    check (version = 1),
  body_base64 text,
  created_at timestamptz not null default now(),
  expires_at timestamptz not null,
  revoked_at timestamptz,
  check (expires_at > created_at),
  check (body_base64 is null or octet_length(body_base64) <= 349528),
  check (
    (revoked_at is null and body_base64 is not null)
    or (revoked_at is not null and body_base64 is null)
  )
);

create index if not exists shared_world_snapshots_expires_at_idx
  on public.shared_world_snapshots (expires_at);

alter table public.shared_world_snapshots enable row level security;
revoke all on table public.shared_world_snapshots from anon, authenticated;

create table if not exists public.shared_world_rate_buckets (
  bucket_key text primary key
    check (bucket_key ~ '^[0-9a-f]{64}$'),
  request_count integer not null
    check (request_count >= 0),
  expires_at timestamptz not null
);

create index if not exists shared_world_rate_buckets_expires_at_idx
  on public.shared_world_rate_buckets (expires_at);

alter table public.shared_world_rate_buckets enable row level security;
revoke all on table public.shared_world_rate_buckets from anon, authenticated;

create or replace function public.create_shared_world_snapshot(
  p_code_hash text,
  p_body_base64 text,
  p_expires_at timestamptz
)
returns boolean
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
declare
  inserted integer;
  body_bytes integer;
  active_bytes bigint;
  record_count integer;
begin
  if p_code_hash !~ '^[0-9a-f]{64}$'
    or p_body_base64 is null
    or octet_length(p_body_base64) > 349528
    or p_expires_at < now() + interval '29 days'
    or p_expires_at > now() + interval '31 days'
  then
    raise exception 'invalid_snapshot';
  end if;

  begin
    body_bytes := octet_length(decode(p_body_base64, 'base64'));
  exception when others then
    raise exception 'invalid_snapshot';
  end;
  if body_bytes < 1 or body_bytes > 262144 then
    raise exception 'invalid_snapshot';
  end if;

  perform pg_advisory_xact_lock(7349371062106001);
  delete from public.shared_world_snapshots
    where coalesce(revoked_at, expires_at) < now() - interval '7 days';

  select count(*),
         coalesce(sum(octet_length(decode(body_base64, 'base64'))), 0)
    into record_count, active_bytes
    from public.shared_world_snapshots
    where body_base64 is not null;

  if record_count >= 1000 or active_bytes + body_bytes > 67108864 then
    raise exception 'snapshot_capacity';
  end if;

  insert into public.shared_world_snapshots (
    code_hash, version, body_base64, expires_at
  ) values (
    p_code_hash, 1, p_body_base64, p_expires_at
  ) on conflict (code_hash) do nothing;
  get diagnostics inserted = row_count;
  return inserted = 1;
end;
$$;

create or replace function public.reserve_shared_world_request(
  p_bucket_key text,
  p_cost integer,
  p_limit integer,
  p_expires_at timestamptz
)
returns boolean
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
declare
  next_count integer;
begin
  if p_bucket_key !~ '^[0-9a-f]{64}$'
    or p_cost < 1 or p_cost > 64
    or p_limit < 1 or p_limit > 10000
    or p_expires_at <= now()
    or p_expires_at > now() + interval '2 days'
  then
    return false;
  end if;

  delete from public.shared_world_rate_buckets where expires_at <= now();
  perform pg_advisory_xact_lock(hashtextextended(p_bucket_key, 0));

  insert into public.shared_world_rate_buckets (
    bucket_key, request_count, expires_at
  ) values (
    p_bucket_key, p_cost, p_expires_at
  )
  on conflict (bucket_key) do update
    set request_count = public.shared_world_rate_buckets.request_count + p_cost,
        expires_at = greatest(
          public.shared_world_rate_buckets.expires_at,
          excluded.expires_at
        )
  returning request_count into next_count;

  if next_count > p_limit then
    update public.shared_world_rate_buckets
      set request_count = request_count - p_cost
      where bucket_key = p_bucket_key;
    return false;
  end if;
  return true;
end;
$$;

revoke all on function public.create_shared_world_snapshot(text, text, timestamptz)
  from public, anon, authenticated;
revoke all on function public.reserve_shared_world_request(text, integer, integer, timestamptz)
  from public, anon, authenticated;
grant execute on function public.create_shared_world_snapshot(text, text, timestamptz)
  to service_role;
grant execute on function public.reserve_shared_world_request(text, integer, integer, timestamptz)
  to service_role;

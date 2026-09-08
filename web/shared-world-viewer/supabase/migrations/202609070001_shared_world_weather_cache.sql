create table if not exists public.shared_world_weather_cache (
  cache_key text primary key
    check (cache_key ~ '^[0-9a-f]{64}$'),
  payload jsonb,
  retry_at timestamptz not null default to_timestamp(0),
  retain_until timestamptz not null default now(),
  lease_token text
    check (lease_token is null or lease_token ~ '^[0-9a-f]{64}$'),
  lease_until timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check ((lease_token is null) = (lease_until is null)),
  check (payload is null or octet_length(payload::text) <= 32768)
);

create index if not exists shared_world_weather_cache_retain_until_idx
  on public.shared_world_weather_cache (retain_until);

alter table public.shared_world_weather_cache enable row level security;
revoke all on table public.shared_world_weather_cache
  from public, anon, authenticated;

create or replace function public.claim_shared_world_weather_cache(
  p_cache_key text,
  p_lease_token text,
  p_lease_expires_at timestamptz
)
returns boolean
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
declare
  existing_lease timestamptz;
  cache_exists boolean;
  record_count integer;
begin
  if p_cache_key !~ '^[0-9a-f]{64}$'
    or p_lease_token !~ '^[0-9a-f]{64}$'
    or p_lease_expires_at <= now() + interval '1 second'
    or p_lease_expires_at > now() + interval '30 seconds'
  then
    return false;
  end if;

  perform pg_advisory_xact_lock(7349371062107001);
  delete from public.shared_world_weather_cache
    where retain_until <= now()
      and (lease_until is null or lease_until <= now());

  select exists(
    select 1 from public.shared_world_weather_cache where cache_key = p_cache_key
  ) into cache_exists;
  if not cache_exists then
    select count(*) into record_count from public.shared_world_weather_cache;
    if record_count >= 2048 then
      return false;
    end if;
    insert into public.shared_world_weather_cache (cache_key)
      values (p_cache_key)
      on conflict (cache_key) do nothing;
  end if;

  select lease_until into existing_lease
    from public.shared_world_weather_cache
    where cache_key = p_cache_key
    for update;
  if existing_lease is not null and existing_lease > now() then
    return false;
  end if;

  update public.shared_world_weather_cache
    set lease_token = p_lease_token,
        lease_until = p_lease_expires_at,
        updated_at = now()
    where cache_key = p_cache_key;
  return true;
end;
$$;

revoke all on function public.claim_shared_world_weather_cache(text, text, timestamptz)
  from public, anon, authenticated;
grant execute on function public.claim_shared_world_weather_cache(text, text, timestamptz)
  to service_role;

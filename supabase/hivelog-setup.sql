-- Hive-Log 0.13.0 – add Hive-Log to the Hive-Notes Supabase project
-- Run once in the SAME Supabase project as Hive-Notes (SQL Editor → New query → paste → Run).
-- It needs Hive-Notes' schema (hn_staff, hn_is_staff, hn_is_admin), which is already there.
-- Safe to run again: it only creates what is missing and replaces functions and policies.
--
-- Who can do what:
--   * every ACTIVE person on the Hive staff list (hn_staff) can sign in to Hive-Log, read every project and send changes;
--   * only Hive admins (hn_staff.role = 'admin') can publish the company template (pick lists, log layout, graphics);
--   * staff are added, turned off and given temporary passwords in Hive-Notes → Admin – there is no separate Hive-Log list.

-- ---------------------------------------------------------------- data
create sequence if not exists public.fieldlog_seq;

create table if not exists public.fieldlog_records (
  id          text primary key,                 -- project id, hole id, or the template id
  kind        text not null,
  project_id  text not null,
  data        jsonb not null,                   -- the full project info or hole record
  updated_at  timestamptz not null,             -- when the record was last edited on a device
  deleted     boolean not null default false,   -- deleted holes stay as tombstones so every device removes them
  updated_by  text,                             -- who sent this version (user name, or email)
  seq         bigint not null default nextval('public.fieldlog_seq')  -- change counter devices pull from
);
alter table public.fieldlog_records drop constraint if exists fieldlog_records_kind_check;
alter table public.fieldlog_records add constraint fieldlog_records_kind_check check (kind in ('project', 'hole', 'config'));
create index if not exists fieldlog_records_seq_idx on public.fieldlog_records (seq);
create index if not exists fieldlog_records_project_idx on public.fieldlog_records (project_id);

-- ---------------------------------------------------------------- rights
create or replace function public.fieldlog_am_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select public.hn_is_admin()
$$;

alter table public.fieldlog_records enable row level security;
drop policy if exists "fieldlog team can read" on public.fieldlog_records;
drop policy if exists hl_records_read on public.fieldlog_records;
create policy hl_records_read on public.fieldlog_records for select to authenticated using (public.hn_is_staff());
-- No insert/update/delete policies: all writes go through fieldlog_push below.

-- Upload a batch of records. A record only replaces the stored one when it is newer, and a deletion always wins.
-- Returns how many were accepted, plus the server's copy of any record that was refused, so the device can correct itself.
drop function if exists public.fieldlog_push(jsonb);
create or replace function public.fieldlog_push(records jsonb)
returns jsonb
language plpgsql security definer set search_path = public
as $$
declare
  r jsonb; n integer := 0; accepted integer; refused jsonb := '[]'::jsonb;
  who text := coalesce((select username from public.hn_staff where id = auth.uid()), auth.jwt()->>'email', '');
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  if not public.hn_is_staff() then raise exception 'not on the Hive staff list (ask an admin in Hive-Notes)'; end if;
  for r in select * from jsonb_array_elements(records) loop
    if r->>'kind' = 'config' and not public.hn_is_admin() then   -- only admins may change the company template
      refused := refused || coalesce((select jsonb_agg(to_jsonb(t)) from public.fieldlog_records t where t.id = r->>'id'), '[]'::jsonb);
      continue;
    end if;
    insert into public.fieldlog_records as t (id, kind, project_id, data, updated_at, deleted, updated_by)
    values (r->>'id', r->>'kind', r->>'project_id', coalesce(r->'data', '{}'::jsonb),
            (r->>'updated_at')::timestamptz, coalesce((r->>'deleted')::boolean, false), who)
    on conflict (id) do update
      set kind = excluded.kind, project_id = excluded.project_id, data = excluded.data,
          updated_at = excluded.updated_at, deleted = excluded.deleted,
          updated_by = excluded.updated_by, seq = nextval('public.fieldlog_seq')
      where not t.deleted and (excluded.deleted or excluded.updated_at > t.updated_at);
    get diagnostics accepted = row_count;
    n := n + accepted;
    if accepted = 0 then
      refused := refused || coalesce((select jsonb_agg(to_jsonb(t)) from public.fieldlog_records t where t.id = r->>'id'), '[]'::jsonb);
    end if;
  end loop;
  return jsonb_build_object('accepted', n, 'refused', refused);
end;
$$;

-- ---------------------------------------------------------------- grants (newer Supabase projects need these spelled out)
revoke all on function public.fieldlog_push(jsonb) from public, anon;
revoke all on function public.fieldlog_am_admin() from public, anon;
grant execute on function public.fieldlog_push(jsonb), public.fieldlog_am_admin() to authenticated;
grant select on public.fieldlog_records to authenticated;
grant select, insert, update, delete on public.fieldlog_records to service_role;
grant usage, select on sequence public.fieldlog_seq to service_role;

create or replace function public.get_cash_moves_page (
  p_search text default null,
  p_from timestamptz default null,
  p_to timestamptz default null,
  p_types text[] default null,
  p_profile_ids uuid[] default null,
  p_sort_by text default 'created_at',
  p_sort_dir text default 'desc',
  p_page_index integer default 0,
  p_page_size integer default 10
) returns table (
  id uuid,
  created_at timestamptz,
  type public.cash_move_type,
  amount decimal(10, 2),
  note text,
  profile_id uuid,
  profile_name text,
  total_count bigint
) language plpgsql security definer
set
  search_path = public as $$
declare
  v_search text;
  v_sort_by text;
  v_sort_dir text;
  v_page_size integer;
  v_page_index integer;
begin
  if not public.is_admin () then
    raise exception 'Solo administradores pueden consultar el historial de caja'
      using errcode = '42501';
  end if;

  v_search := lower(extensions.unaccent (btrim (coalesce(p_search, ''))));
  v_sort_by := case
    when p_sort_by in ('created_at', 'amount', 'type', 'profile_name') then p_sort_by
    else 'created_at'
  end;
  v_sort_dir := case
    when lower(coalesce(p_sort_dir, 'desc')) in ('asc', 'desc')
      then lower(coalesce(p_sort_dir, 'desc'))
    else 'desc'
  end;
  v_page_size := least(greatest(coalesce(p_page_size, 10), 1), 50);
  v_page_index := greatest(coalesce(p_page_index, 0), 0);

  return query
  with base as (
    select
      m.id,
      m.created_at,
      m.type,
      m.amount,
      m.note,
      m.profile_id,
      coalesce(pr.full_name, '—') as profile_name,
      count(*) over () as total_count
    from public.cash_moves m
    left join public.profiles pr on pr.id = m.profile_id
    where (p_from is null or m.created_at >= p_from)
      and (p_to is null or m.created_at < p_to)
      and (
        v_search = ''
        or position(v_search in lower(extensions.unaccent (btrim (m.note)))) > 0
        or position(v_search in lower(extensions.unaccent (btrim (coalesce(pr.full_name, ''))))) > 0
      )
      and (
        p_types is null
        or cardinality(p_types) = 0
        or m.type::text = any(p_types)
      )
      and (
        p_profile_ids is null
        or cardinality(p_profile_ids) = 0
        or m.profile_id = any(p_profile_ids)
      )
  ),
  page_rows as (
    select b.*
    from base b
    order by
      case when v_sort_by = 'created_at' and v_sort_dir = 'desc'
        then b.created_at end desc nulls last,
      case when v_sort_by = 'created_at' and v_sort_dir = 'asc'
        then b.created_at end asc nulls last,
      case when v_sort_by = 'amount' and v_sort_dir = 'desc'
        then b.amount end desc nulls last,
      case when v_sort_by = 'amount' and v_sort_dir = 'asc'
        then b.amount end asc nulls last,
      case when v_sort_by = 'type' and v_sort_dir = 'desc'
        then b.type::text end desc nulls last,
      case when v_sort_by = 'type' and v_sort_dir = 'asc'
        then b.type::text end asc nulls last,
      case when v_sort_by = 'profile_name' and v_sort_dir = 'desc'
        then lower(b.profile_name) end desc nulls last,
      case when v_sort_by = 'profile_name' and v_sort_dir = 'asc'
        then lower(b.profile_name) end asc nulls last,
      b.id asc
    offset v_page_index * v_page_size
    limit v_page_size
  )
  select
    pr.id,
    pr.created_at,
    pr.type,
    pr.amount,
    pr.note,
    pr.profile_id,
    pr.profile_name,
    pr.total_count
  from page_rows pr;
end;
$$;

revoke all on function public.get_cash_moves_page (
  text,
  timestamptz,
  timestamptz,
  text[],
  uuid[],
  text,
  text,
  integer,
  integer
)
from
  public,
  anon;

grant
execute on function public.get_cash_moves_page (
  text,
  timestamptz,
  timestamptz,
  text[],
  uuid[],
  text,
  text,
  integer,
  integer
) to authenticated;

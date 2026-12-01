create or replace function public.get_cash_closings_page (
  p_search text default null,
  p_from timestamptz default null,
  p_to timestamptz default null,
  p_profile_ids uuid[] default null,
  p_sort_by text default 'created_at',
  p_sort_dir text default 'desc',
  p_page_index integer default 0,
  p_page_size integer default 10
) returns table (
  id uuid,
  created_at timestamptz,
  period_start timestamptz,
  profile_id uuid,
  profile_name text,
  opening_cash decimal(10, 2),
  cash_sales decimal(10, 2),
  cash_refunds decimal(10, 2),
  cash_deposits decimal(10, 2),
  cash_withdrawals decimal(10, 2),
  expected_cash decimal(10, 2),
  counted_cash decimal(10, 2),
  difference decimal(10, 2),
  qr_sales decimal(10, 2),
  qr_refunds decimal(10, 2),
  note text,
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
    when p_sort_by in ('created_at', 'difference', 'counted_cash', 'expected_cash') then p_sort_by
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
      c.id,
      c.created_at,
      c.period_start,
      c.profile_id,
      coalesce(pr.full_name, '—') as profile_name,
      c.opening_cash,
      c.cash_sales,
      c.cash_refunds,
      c.cash_deposits,
      c.cash_withdrawals,
      c.expected_cash,
      c.counted_cash,
      c.difference,
      c.qr_sales,
      c.qr_refunds,
      c.note,
      count(*) over () as total_count
    from public.cash_closings c
    left join public.profiles pr on pr.id = c.profile_id
    where (p_from is null or c.created_at >= p_from)
      and (p_to is null or c.created_at < p_to)
      and (
        v_search = ''
        or position(v_search in lower(extensions.unaccent (btrim (coalesce(c.note, ''))))) > 0
        or position(v_search in lower(extensions.unaccent (btrim (coalesce(pr.full_name, ''))))) > 0
      )
      and (
        p_profile_ids is null
        or cardinality(p_profile_ids) = 0
        or c.profile_id = any(p_profile_ids)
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
      case when v_sort_by = 'difference' and v_sort_dir = 'desc'
        then b.difference end desc nulls last,
      case when v_sort_by = 'difference' and v_sort_dir = 'asc'
        then b.difference end asc nulls last,
      case when v_sort_by = 'counted_cash' and v_sort_dir = 'desc'
        then b.counted_cash end desc nulls last,
      case when v_sort_by = 'counted_cash' and v_sort_dir = 'asc'
        then b.counted_cash end asc nulls last,
      case when v_sort_by = 'expected_cash' and v_sort_dir = 'desc'
        then b.expected_cash end desc nulls last,
      case when v_sort_by = 'expected_cash' and v_sort_dir = 'asc'
        then b.expected_cash end asc nulls last,
      b.id asc
    offset v_page_index * v_page_size
    limit v_page_size
  )
  select
    pr.id,
    pr.created_at,
    pr.period_start,
    pr.profile_id,
    pr.profile_name,
    pr.opening_cash,
    pr.cash_sales,
    pr.cash_refunds,
    pr.cash_deposits,
    pr.cash_withdrawals,
    pr.expected_cash,
    pr.counted_cash,
    pr.difference,
    pr.qr_sales,
    pr.qr_refunds,
    pr.note,
    pr.total_count
  from page_rows pr;
end;
$$;

revoke all on function public.get_cash_closings_page (
  text,
  timestamptz,
  timestamptz,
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
execute on function public.get_cash_closings_page (
  text,
  timestamptz,
  timestamptz,
  uuid[],
  text,
  text,
  integer,
  integer
) to authenticated;

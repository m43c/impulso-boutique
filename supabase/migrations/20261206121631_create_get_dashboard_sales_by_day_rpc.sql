create or replace function public.get_dashboard_sales_by_day (p_from timestamptz, p_to timestamptz) returns table (
  sale_day date,
  sales_amount decimal(10, 2),
  sales_count bigint
) language plpgsql security definer
set
  search_path = public as $$
begin
  if not public.is_admin () then
    raise exception 'Solo administradores pueden consultar las ventas por día'
      using errcode = '42501';
  end if;

  return query
  with bounds as (
    select
      (p_from at time zone 'America/La_Paz')::date as start_day,
      ((p_to - interval '1 microsecond') at time zone 'America/La_Paz')::date as end_day
  ),
  days as (
    select
      generate_series(b.start_day::timestamp, b.end_day::timestamp, interval '1 day')::date as sale_day
    from bounds b
  ),
  daily as (
    select
      (s.created_at at time zone 'America/La_Paz')::date as sale_day,
      sum(s.total_amount)::decimal(10, 2) as sales_amount,
      count(*)::bigint as sales_count
    from public.sales s
    where s.payment_method is not null
      and (p_from is null or s.created_at >= p_from)
      and (p_to is null or s.created_at < p_to)
    group by 1
  )
  select
    d.sale_day,
    coalesce(daily.sales_amount, 0)::decimal(10, 2),
    coalesce(daily.sales_count, 0)::bigint
  from days d
  left join daily on daily.sale_day = d.sale_day
  order by d.sale_day;
end;
$$;

revoke all on function public.get_dashboard_sales_by_day (timestamptz, timestamptz)
from
  public,
  anon;

grant
execute on function public.get_dashboard_sales_by_day (timestamptz, timestamptz) to authenticated;

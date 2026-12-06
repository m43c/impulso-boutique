create or replace function public.get_dashboard_sales_by_method (
  p_from timestamptz,
  p_to timestamptz
) returns table (
  payment_method public.payment_type,
  sales_amount decimal(10, 2),
  sales_count bigint
) language plpgsql security definer
set
  search_path = public as $$
begin
  if not public.is_admin () then
    raise exception 'Solo administradores pueden consultar las ventas por método de pago'
      using errcode = '42501';
  end if;

  return query
  with methods as (
    select unnest(enum_range(null::public.payment_type)) as payment_method
  ),
  totals as (
    select
      s.payment_method,
      sum(s.total_amount)::decimal(10, 2) as sales_amount,
      count(*)::bigint as sales_count
    from public.sales s
    where s.payment_method is not null
      and (p_from is null or s.created_at >= p_from)
      and (p_to is null or s.created_at < p_to)
    group by s.payment_method
  )
  select
    m.payment_method,
    coalesce(t.sales_amount, 0)::decimal(10, 2),
    coalesce(t.sales_count, 0)::bigint
  from methods m
  left join totals t on t.payment_method = m.payment_method
  order by m.payment_method;
end;
$$;

revoke all on function public.get_dashboard_sales_by_method (timestamptz, timestamptz)
from
  public,
  anon;

grant
execute on function public.get_dashboard_sales_by_method (timestamptz, timestamptz) to authenticated;

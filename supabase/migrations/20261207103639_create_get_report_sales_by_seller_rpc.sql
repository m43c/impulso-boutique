create or replace function public.get_report_sales_by_seller (
  p_from timestamptz default null,
  p_to timestamptz default null
) returns table (
  profile_id uuid,
  seller_name text,
  sales_count bigint,
  sales_amount decimal(10, 2),
  avg_sale_amount decimal(10, 2)
) language plpgsql security definer
set
  search_path = public as $$
begin
  if not public.is_admin () then
    raise exception 'Solo administradores pueden consultar el reporte de ventas por vendedor'
      using errcode = '42501';
  end if;

  if p_from is not null and p_to is not null and p_from >= p_to then
    raise exception 'El rango de fechas no es válido'
      using errcode = '22023';
  end if;

  return query
  with report as (
    select
      s.profile_id,
      coalesce(pr.full_name, '—') as seller_name,
      count(*)::bigint as sales_count,
      coalesce(sum(s.total_amount), 0)::decimal(10, 2) as sales_amount,
      (
        coalesce(sum(s.total_amount), 0) / count(*)
      )::decimal(10, 2) as avg_sale_amount
    from public.sales s
    left join public.profiles pr on pr.id = s.profile_id
    where s.payment_method is not null
      and (p_from is null or s.created_at >= p_from)
      and (p_to is null or s.created_at < p_to)
    group by s.profile_id, pr.full_name
  )
  select
    r.profile_id,
    r.seller_name,
    r.sales_count,
    r.sales_amount,
    r.avg_sale_amount
  from report r
  order by r.sales_amount desc, r.seller_name asc, r.profile_id asc;
end;
$$;

revoke all on function public.get_report_sales_by_seller (timestamptz, timestamptz)
from
  public,
  anon;

grant
execute on function public.get_report_sales_by_seller (timestamptz, timestamptz) to authenticated;

create or replace function public.get_report_products (
  p_from timestamptz default null,
  p_to timestamptz default null
) returns table (
  product_id uuid,
  product_name text,
  category text,
  units_sold bigint,
  sales_amount decimal(10, 2),
  units_returned bigint,
  return_rate decimal(5, 2),
  estimated_margin decimal(10, 2)
) language plpgsql security definer
set
  search_path = public as $$
declare
  v_from timestamptz;
  v_to timestamptz;
begin
  if not public.is_admin () then
    raise exception 'Solo administradores pueden consultar el reporte de productos'
      using errcode = '42501';
  end if;

  v_from := coalesce(p_from, now() - interval '30 days');
  v_to := coalesce(p_to, now());

  if v_from >= v_to then
    raise exception 'El rango de fechas no es válido'
      using errcode = '22023';
  end if;

  return query
  with
    sales_stats as (
      select
        pu.product_id,
        count(*)::bigint as units_sold,
        coalesce(sum(sd.unit_price), 0)::decimal(10, 2) as sales_amount
      from public.sale_details sd
      join public.sales s on s.id = sd.sale_id
      join public.product_units pu on pu.id = sd.product_unit_id
      where s.payment_method is not null
        and s.created_at >= v_from
        and s.created_at < v_to
      group by pu.product_id
    ),
    returns_stats as (
      select
        pu.product_id,
        count(*)::bigint as units_returned,
        coalesce(
          sum(sd.unit_price) filter (where r.type = 'refund'),
          0
        )::decimal(10, 2) as refunded_amount
      from public.returns r
      join public.sale_details sd on sd.id = r.sale_detail_id
      join public.sales s on s.id = sd.sale_id
      join public.product_units pu on pu.id = sd.product_unit_id
      where s.payment_method is not null
        and s.created_at >= v_from
        and s.created_at < v_to
      group by pu.product_id
    ),
    base as (
      select
        p.id as product_id,
        p.name as product_name,
        p.category,
        coalesce(ss.units_sold, 0)::bigint as units_sold,
        coalesce(ss.sales_amount, 0)::decimal(10, 2) as sales_amount,
        coalesce(rs.units_returned, 0)::bigint as units_returned,
        coalesce(rs.refunded_amount, 0)::decimal(10, 2) as refunded_amount,
        pc.cost
      from public.products p
      left join sales_stats ss on ss.product_id = p.id
      left join returns_stats rs on rs.product_id = p.id
      left join public.product_costs pc on pc.product_id = p.id
      where p.is_active = true
    ),
    final as (
      select
        b.*,
        case
          when b.units_sold = 0 then 0::decimal(5, 2)
          else (least(b.units_returned::numeric / b.units_sold, 1) * 100)::decimal(5, 2)
        end as return_rate,
        case
          when b.cost is null then null
          else (
            b.sales_amount - b.refunded_amount - (b.units_sold * b.cost)
          )::decimal(10, 2)
        end as estimated_margin
      from base b
    )
  select
    f.product_id,
    f.product_name,
    f.category,
    f.units_sold,
    f.sales_amount,
    f.units_returned,
    f.return_rate,
    f.estimated_margin
  from final f
  order by f.units_sold desc, f.sales_amount desc, f.product_name asc, f.product_id asc;
end;
$$;

revoke all on function public.get_report_products (timestamptz, timestamptz)
from
  public,
  anon;

grant
execute on function public.get_report_products (timestamptz, timestamptz) to authenticated;

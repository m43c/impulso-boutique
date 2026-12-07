create or replace function public.get_report_inventory (
  p_from timestamptz default null,
  p_to timestamptz default null
) returns table (
  product_id uuid,
  product_name text,
  category text,
  stock bigint,
  retail_value decimal(10, 2),
  cost_value decimal(10, 2),
  status text,
  units_sold bigint,
  turnover_rate decimal(10, 2)
) language plpgsql security definer
set
  search_path = public as $$
declare
  v_from timestamptz;
  v_to timestamptz;
begin
  if not public.is_admin () then
    raise exception 'Solo administradores pueden consultar el reporte de inventario'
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
    product_stock as (
      select
        pu.product_id,
        count(*)::bigint as stock
      from public.product_units pu
      where pu.status = 'available'
      group by pu.product_id
    ),
    product_sales as (
      select
        pu.product_id,
        count(*)::bigint as units_sold
      from public.sale_details sd
      join public.sales s on s.id = sd.sale_id
      join public.product_units pu on pu.id = sd.product_unit_id
      where s.payment_method is not null
        and s.created_at >= v_from
        and s.created_at < v_to
      group by pu.product_id
    ),
    product_moves as (
      select
        pu.product_id,
        count(*) filter (
          where im.previous_status = 'available'
            and im.new_status is distinct from 'available'
        )::bigint as units_out,
        count(*) filter (
          where im.previous_status is distinct from 'available'
            and im.new_status = 'available'
        )::bigint as units_in
      from public.inventory_moves im
      join public.product_units pu on pu.id = im.product_unit_id
      where im.created_at >= v_from
        and im.created_at < v_to
      group by pu.product_id
    ),
    base as (
      select
        p.id as product_id,
        p.name as product_name,
        p.category,
        coalesce(ps.stock, 0)::bigint as stock,
        p.min_stock,
        p.price,
        pc.cost,
        coalesce(pss.units_sold, 0)::bigint as units_sold,
        coalesce(pm.units_out, 0)::bigint as units_out,
        coalesce(pm.units_in, 0)::bigint as units_in
      from public.products p
      left join product_stock ps on ps.product_id = p.id
      left join product_sales pss on pss.product_id = p.id
      left join product_moves pm on pm.product_id = p.id
      left join public.product_costs pc on pc.product_id = p.id
      where p.is_active = true
    ),
    calculated as (
      select
        b.*,
        (b.stock * b.price)::decimal(10, 2) as retail_value,
        case
          when b.cost is not null then (b.stock * b.cost)::decimal(10, 2)
          else null
        end as cost_value,
        greatest(b.stock + b.units_out - b.units_in, 0)::numeric as stock_initial
      from base b
    ),
    final as (
      select
        c.*,
        ((c.stock_initial + c.stock) / 2.0) as avg_stock,
        case
          when c.stock <= c.min_stock then 'low'
          when c.units_sold = 0 and c.stock > 0 then 'stale'
          else 'ok'
        end as status
      from calculated c
    )
  select
    f.product_id,
    f.product_name,
    f.category,
    f.stock,
    f.retail_value,
    f.cost_value,
    f.status,
    f.units_sold,
    case
      when f.avg_stock > 0
        then round(f.units_sold::numeric / f.avg_stock, 2)::decimal(10, 2)
      else null
    end as turnover_rate
  from final f
  order by f.product_name asc, f.product_id asc;
end;
$$;

revoke all on function public.get_report_inventory (timestamptz, timestamptz)
from
  public,
  anon;

grant
execute on function public.get_report_inventory (timestamptz, timestamptz) to authenticated;

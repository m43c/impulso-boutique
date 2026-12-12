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
    units as (
      select
        pu.product_id,
        sd.unit_price,
        (r.id is not null) as is_returned,
        (r.type = 'refund') as is_refund,
        pu.status as unit_status,
        pc.cost as unit_cost,
        rpc.cost as replacement_cost
      from public.sale_details sd
      join public.sales s on s.id = sd.sale_id
      join public.product_units pu on pu.id = sd.product_unit_id
      left join public.product_costs pc on pc.product_id = pu.product_id
      left join public.returns r on r.sale_detail_id = sd.id
      left join public.sale_details rsd on rsd.id = r.replacement_sale_detail_id
      left join public.product_units rpu on rpu.id = rsd.product_unit_id
      left join public.product_costs rpc on rpc.product_id = rpu.product_id
      where s.payment_method is not null
        and s.created_at >= v_from
        and s.created_at < v_to
    ),
    unit_costs as (
      select
        u.product_id,
        u.is_returned,
        u.unit_price as gross_amount,
        case
          when u.is_refund then 0::decimal(10, 2)
          else u.unit_price
        end as net_revenue,
        case
          when not u.is_returned then u.unit_cost
          when u.is_refund then
            case when u.unit_status = 'unavailable' then u.unit_cost else 0 end
          else
            u.replacement_cost
            + case when u.unit_status = 'unavailable' then u.unit_cost else 0 end
        end as cost_consumed,
        case
          when not u.is_returned then u.unit_cost is null
          when u.is_refund then
            u.unit_status = 'unavailable' and u.unit_cost is null
          else
            u.replacement_cost is null
            or (u.unit_status = 'unavailable' and u.unit_cost is null)
        end as cost_missing
      from units u
    ),
    product_stats as (
      select
        c.product_id,
        count(*)::bigint as units_sold,
        coalesce(sum(c.gross_amount), 0)::decimal(10, 2) as sales_amount,
        (count(*) filter (where c.is_returned))::bigint as units_returned,
        case
          when bool_or(c.cost_missing) then null
          else (coalesce(sum(c.net_revenue), 0) - coalesce(sum(c.cost_consumed), 0))::decimal(10, 2)
        end as estimated_margin
      from unit_costs c
      group by c.product_id
    )
  select
    p.id as product_id,
    p.name as product_name,
    p.category,
    coalesce(ps.units_sold, 0)::bigint as units_sold,
    coalesce(ps.sales_amount, 0)::decimal(10, 2) as sales_amount,
    coalesce(ps.units_returned, 0)::bigint as units_returned,
    case
      when coalesce(ps.units_sold, 0) = 0 then 0::decimal(5, 2)
      else (
        least(coalesce(ps.units_returned, 0)::numeric / ps.units_sold, 1) * 100
      )::decimal(5, 2)
    end as return_rate,
    case
      when pc.cost is null then null
      when ps.product_id is null then 0::decimal(10, 2)
      else ps.estimated_margin
    end as estimated_margin
  from public.products p
  left join product_stats ps on ps.product_id = p.id
  left join public.product_costs pc on pc.product_id = p.id
  where p.is_active = true
  order by
    coalesce(ps.units_sold, 0) desc,
    coalesce(ps.sales_amount, 0) desc,
    p.name asc,
    p.id asc;
end;
$$;

revoke all on function public.get_report_products (timestamptz, timestamptz)
from
  public,
  anon;

grant
execute on function public.get_report_products (timestamptz, timestamptz) to authenticated;

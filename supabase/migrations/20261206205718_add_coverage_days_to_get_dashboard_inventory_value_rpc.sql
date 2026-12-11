drop function if exists public.get_dashboard_inventory_value (integer);

create or replace function public.get_dashboard_inventory_value (p_days integer default 30) returns table (
  units_in_stock bigint,
  retail_value decimal(10, 2),
  cost_value decimal(10, 2),
  products_without_cost bigint,
  products_total bigint,
  units_sold bigint,
  coverage_days integer,
  turnover_rate decimal(10, 2)
) language plpgsql security definer
set
  search_path = public as $$
declare
  v_days integer;
  v_today date;
  v_from timestamptz;
  v_to timestamptz;
  v_units_in_stock bigint := 0;
  v_retail_value decimal(10, 2) := 0;
  v_cost_value decimal(10, 2);
  v_products_without_cost bigint := 0;
  v_products_total bigint := 0;
  v_units_sold bigint := 0;
  v_units_out bigint := 0;
  v_units_in bigint := 0;
  v_stock_initial numeric;
  v_avg_stock numeric;
  v_has_costs boolean;
begin
  if not public.is_admin () then
    raise exception 'Solo administradores pueden consultar el valor del inventario'
      using errcode = '42501';
  end if;

  v_days := least(greatest(coalesce(p_days, 30), 1), 365);
  v_today := (timezone('America/La_Paz', now()))::date;
  v_from := ((v_today - (v_days - 1))::timestamp at time zone 'America/La_Paz');
  v_to := ((v_today + 1)::timestamp at time zone 'America/La_Paz');

  select count(*)
  into v_units_in_stock
  from public.product_units pu
  where pu.status = 'available';

  select coalesce(sum(p.price), 0)
  into v_retail_value
  from public.product_units pu
  join public.products p on p.id = pu.product_id
  where pu.status = 'available';

  select
    count(distinct p.id),
    count(distinct p.id) filter (where pc.product_id is null)
  into v_products_total, v_products_without_cost
  from public.product_units pu
  join public.products p on p.id = pu.product_id
  left join public.product_costs pc on pc.product_id = p.id
  where pu.status = 'available';

  select exists (
    select 1
    from public.product_costs
  )
  into v_has_costs;

  if v_has_costs then
    select coalesce(sum(pc.cost), 0)
    into v_cost_value
    from public.product_units pu
    join public.product_costs pc on pc.product_id = pu.product_id
    where pu.status = 'available';
  else
    v_cost_value := null;
  end if;

  select count(*)
  into v_units_sold
  from public.sale_details sd
  join public.sales s on s.id = sd.sale_id
  where s.payment_method is not null
    and s.created_at >= v_from
    and s.created_at < v_to;

  select
    count(*) filter (
      where im.previous_status = 'available'
        and im.new_status is distinct from 'available'
    ),
    count(*) filter (
      where im.previous_status is distinct from 'available'
        and im.new_status = 'available'
    )
  into v_units_out, v_units_in
  from public.inventory_moves im
  where im.created_at >= v_from
    and im.created_at < v_to;

  v_stock_initial := greatest(v_units_in_stock + v_units_out - v_units_in, 0);
  v_avg_stock := (v_stock_initial + v_units_in_stock) / 2.0;

  return query
  select
    v_units_in_stock,
    v_retail_value,
    v_cost_value,
    v_products_without_cost,
    v_products_total,
    v_units_sold,
    case
      when v_units_sold > 0
        then round(v_units_in_stock::numeric / (v_units_sold::numeric / v_days))::integer
      else null
    end,
    case
      when v_avg_stock > 0 then round(v_units_sold / v_avg_stock, 2)::decimal(10, 2)
      else null
    end;
end;
$$;

revoke all on function public.get_dashboard_inventory_value (integer)
from
  public,
  anon;

grant
execute on function public.get_dashboard_inventory_value (integer) to authenticated;

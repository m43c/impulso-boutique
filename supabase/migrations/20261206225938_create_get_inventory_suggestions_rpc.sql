create or replace function public.get_inventory_suggestions (
  p_kind text default null,
  p_demand_days integer default 30,
  p_restock_days integer default 7,
  p_limit integer default 50
) returns table (
  kind text,
  product_id uuid,
  product_name text,
  category text,
  stock bigint,
  min_stock integer,
  units_sold bigint,
  avg_daily_sales numeric(10, 2),
  coverage_days integer,
  suggested_qty integer,
  last_sale_at timestamptz,
  days_since_last_sale integer
) language plpgsql security definer
set
  search_path = public as $$
declare
  v_kind text;
  v_demand_days integer;
  v_restock_days integer;
  v_buffer_days constant integer := 3;
  v_target_days integer;
  v_limit integer;
  v_today date;
  v_from timestamptz;
  v_to timestamptz;
begin
  if not public.is_admin () then
    raise exception 'Solo administradores pueden consultar las sugerencias de inventario'
      using errcode = '42501';
  end if;

  v_kind := nullif(lower(trim(coalesce(p_kind, ''))), '');

  if v_kind is not null and v_kind not in ('stale', 'restock') then
    raise exception 'Tipo de sugerencia inválido: %', p_kind
      using errcode = '22023';
  end if;

  v_demand_days := least(greatest(coalesce(p_demand_days, 30), 1), 365);
  v_restock_days := least(greatest(coalesce(p_restock_days, 7), 1), 90);
  v_target_days := v_restock_days + v_buffer_days;
  v_limit := least(greatest(coalesce(p_limit, 50), 1), 200);

  v_today := (timezone('America/La_Paz', now()))::date;
  v_from := ((v_today - (v_demand_days - 1))::timestamp at time zone 'America/La_Paz');
  v_to := ((v_today + 1)::timestamp at time zone 'America/La_Paz');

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
    sales_stats as (
      select
        pu.product_id,
        count(*) filter (
          where s.created_at >= v_from
            and s.created_at < v_to
        )::bigint as units_sold,
        max(s.created_at) as last_sale_at
      from public.sale_details sd
      join public.sales s on s.id = sd.sale_id
      join public.product_units pu on pu.id = sd.product_unit_id
      where s.payment_method is not null
      group by pu.product_id
    ),
    base as (
      select
        p.id as product_id,
        p.name as product_name,
        p.category,
        coalesce(ps.stock, 0)::bigint as stock,
        p.min_stock,
        coalesce(ss.units_sold, 0)::bigint as units_sold,
        case
          when coalesce(ss.units_sold, 0) > 0
            then coalesce(ss.units_sold, 0)::numeric / v_demand_days
          else 0
        end as avg_daily_sales,
        ss.last_sale_at,
        case
          when ss.last_sale_at is not null
            then v_today - (timezone('America/La_Paz', ss.last_sale_at))::date
          else null
        end as days_since_last_sale
      from public.products p
      left join product_stock ps on ps.product_id = p.id
      left join sales_stats ss on ss.product_id = p.id
      where p.is_active = true
    ),
    suggestions as (
      select
        'stale'::text as kind,
        b.product_id,
        b.product_name,
        b.category,
        b.stock,
        b.min_stock,
        b.units_sold,
        b.avg_daily_sales,
        null::integer as coverage_days,
        0 as suggested_qty,
        b.last_sale_at,
        b.days_since_last_sale
      from base b
      where b.units_sold = 0
        and b.stock > 0

      union all

      select
        'restock'::text as kind,
        b.product_id,
        b.product_name,
        b.category,
        b.stock,
        b.min_stock,
        b.units_sold,
        b.avg_daily_sales,
        floor(b.stock::numeric / b.avg_daily_sales)::integer as coverage_days,
        greatest(
          ceil(b.avg_daily_sales * v_target_days)::integer - b.stock::integer,
          b.min_stock - b.stock::integer,
          0
        ) as suggested_qty,
        b.last_sale_at,
        b.days_since_last_sale
      from base b
      where b.units_sold > 0
        and (
          b.stock::numeric / b.avg_daily_sales < v_target_days
          or b.stock <= b.min_stock
        )
    )
  select
    s.kind,
    s.product_id,
    s.product_name,
    s.category,
    s.stock,
    s.min_stock,
    s.units_sold,
    s.avg_daily_sales,
    s.coverage_days,
    s.suggested_qty,
    s.last_sale_at,
    s.days_since_last_sale
  from suggestions s
  where (v_kind is null or s.kind = v_kind)
    and (s.kind <> 'restock' or s.suggested_qty > 0)
  order by
    s.kind,
    case when s.kind = 'stale' then s.last_sale_at end asc nulls first,
    case when s.kind = 'stale' then s.stock end desc,
    case when s.kind = 'restock' then s.coverage_days end asc,
    case when s.kind = 'restock' then s.stock end asc,
    s.product_name asc,
    s.product_id asc
  limit v_limit;
end;
$$;

revoke all on function public.get_inventory_suggestions (text, integer, integer, integer)
from
  public,
  anon;

grant
execute on function public.get_inventory_suggestions (text, integer, integer, integer) to authenticated;

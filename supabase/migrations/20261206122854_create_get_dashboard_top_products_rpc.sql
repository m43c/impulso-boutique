create or replace function public.get_dashboard_top_products (
  p_from timestamptz,
  p_to timestamptz,
  p_limit integer default 5
) returns table (
  product_id uuid,
  product_name text,
  units_sold bigint,
  sales_amount decimal(10, 2)
) language plpgsql security definer
set
  search_path = public as $$
declare
  v_is_admin boolean;
  v_limit integer;
begin
  if not exists (
    select 1
    from public.profiles
    where id = auth.uid ()
      and role in ('admin', 'advisor', 'cashier')
      and is_active = true
  ) then
    raise exception 'Solo administradores, vendedores y cajeros pueden consultar el top de productos'
      using errcode = '42501';
  end if;

  v_is_admin := public.is_admin ();
  v_limit := least(greatest(coalesce(p_limit, 5), 1), 50);

  return query
  select
    t.product_id,
    t.product_name,
    t.units_sold,
    t.sales_amount
  from (
    select
      p.id as product_id,
      p.name as product_name,
      count(*)::bigint as units_sold,
      case
        when v_is_admin then sum(sd.unit_price)::decimal(10, 2)
        else null
      end as sales_amount
    from public.sale_details sd
    join public.sales s on s.id = sd.sale_id
    join public.product_units pu on pu.id = sd.product_unit_id
    join public.products p on p.id = pu.product_id
    where s.payment_method is not null
      and (p_from is null or s.created_at >= p_from)
      and (p_to is null or s.created_at < p_to)
    group by p.id, p.name
  ) t
  order by t.units_sold desc, t.product_name asc, t.product_id asc
  limit v_limit;
end;
$$;

revoke all on function public.get_dashboard_top_products (timestamptz, timestamptz, integer)
from
  public,
  anon;

grant
execute on function public.get_dashboard_top_products (timestamptz, timestamptz, integer) to authenticated;

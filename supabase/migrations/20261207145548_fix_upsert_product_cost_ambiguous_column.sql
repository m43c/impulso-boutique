create or replace function public.upsert_product_cost (p_product_id uuid, p_cost numeric default null) returns table (
  product_id uuid,
  cost decimal(10, 2),
  updated_at timestamptz
) language plpgsql security definer
set
  search_path = public as $$
#variable_conflict use_column
declare
  v_cost decimal(10, 2) := p_cost;
begin
  if not public.is_admin () then
    raise exception 'Solo administradores pueden registrar costos'
      using errcode = '42501';
  end if;

  if p_product_id is null then
    raise exception 'El producto es obligatorio'
      using errcode = '22023';
  end if;

  if not exists (
    select 1
    from public.products p
    where p.id = p_product_id
  ) then
    raise exception 'El producto no existe'
      using errcode = '22023';
  end if;

  if v_cost is null then
    delete from public.product_costs pc
    where pc.product_id = p_product_id;

    return query
    select
      p_product_id,
      null::decimal(10, 2),
      null::timestamptz;

    return;
  end if;

  if v_cost < 0 then
    raise exception 'El costo no puede ser negativo'
      using errcode = '22023';
  end if;

  return query
  insert into public.product_costs (product_id, cost, updated_at)
  values (p_product_id, v_cost, now())
  on conflict (product_id) do update
    set cost = excluded.cost,
        updated_at = now()
  returning
    product_costs.product_id,
    product_costs.cost,
    product_costs.updated_at;
end;
$$;

revoke all on function public.upsert_product_cost (uuid, numeric)
from
  public,
  anon;

grant
execute on function public.upsert_product_cost (uuid, numeric) to authenticated;

create or replace function public.get_sale_detail (p_sale_id uuid) returns table (
  id uuid,
  created_at timestamptz,
  profile_id uuid,
  profile_name text,
  payment_method public.payment_type,
  total_amount decimal(10, 2),
  refunded_amount decimal(10, 2),
  net_amount decimal(10, 2),
  items_count integer,
  returnable_until timestamptz,
  units public.recent_sale_item[],
  return_details jsonb
) language plpgsql security definer
set
  search_path = public as $$
declare
  v_refunded_amount decimal(10, 2);
begin
  if not public.is_admin () then
    raise exception 'Solo administradores pueden consultar el detalle de ventas'
      using errcode = '42501';
  end if;

  select coalesce(sum(sd.unit_price), 0)
    into v_refunded_amount
    from public.sale_details sd
    join public.returns r on r.sale_detail_id = sd.id
   where sd.sale_id = p_sale_id
     and r.type = 'refund';

  return query
  select
    s.id,
    s.created_at,
    s.profile_id,
    coalesce(pr.full_name, '—') as profile_name,
    s.payment_method,
    s.total_amount,
    v_refunded_amount as refunded_amount,
    s.total_amount - v_refunded_amount as net_amount,
    (
      select count(*)::integer
      from public.sale_details sd
      where sd.sale_id = s.id
    ) as items_count,
    s.created_at + interval '24 hours' as returnable_until,
    coalesce(
      array_agg(
        row(
          sd.product_unit_id,
          p.name,
          p.color,
          p.size,
          p.image_public_id,
          sd.unit_price,
          sd.id,
          lf.is_replacement_unit,
          lf.can_return,
          lf.can_refund,
          lf.return_info,
          lf.replaced_info
        )::public.recent_sale_item
        order by p.name, sd.product_unit_id
      ) filter (where sd.id is not null),
      array[]::public.recent_sale_item[]
    ) as units,
    coalesce((
      select jsonb_agg(
        jsonb_build_object(
          'id', r.id,
          'sale_detail_id', r.sale_detail_id,
          'type', r.type,
          'reason', r.reason,
          'note', r.note,
          'created_at', r.created_at,
          'profile_name', coalesce(rp.full_name, '—'),
          'unit_id', ru.id,
          'unit_code', left(ru.id::text, 8),
          'product_name', rproduct.name,
          'color', rproduct.color,
          'size', rproduct.size,
          'replacement_sale_detail_id', r.replacement_sale_detail_id,
          'replacement_unit_id', repl_u.id,
          'replacement_unit_code', left(repl_u.id::text, 8),
          'replacement_product_name', repl_product.name,
          'replacement_color', repl_product.color,
          'replacement_size', repl_product.size
        )
        order by r.created_at
      )
      from public.returns r
      join public.sale_details rsd on rsd.id = r.sale_detail_id
      join public.product_units ru on ru.id = rsd.product_unit_id
      join public.products rproduct on rproduct.id = ru.product_id
      left join public.profiles rp on rp.id = r.profile_id
      left join public.sale_details repl_sd on repl_sd.id = r.replacement_sale_detail_id
      left join public.product_units repl_u on repl_u.id = repl_sd.product_unit_id
      left join public.products repl_product on repl_product.id = repl_u.product_id
      where rsd.sale_id = s.id
    ), '[]'::jsonb) as return_details
  from public.sales s
  left join public.profiles pr on pr.id = s.profile_id
  left join public.sale_details sd on sd.sale_id = s.id
  left join public.product_units pu on pu.id = sd.product_unit_id
  left join public.products p on p.id = pu.product_id
  left join lateral (
    select
      exists (
        select 1
        from public.returns r
        where r.replacement_sale_detail_id = sd.id
      ) as is_replacement_unit,
      (
        not exists (
          select 1
          from public.returns r
          where r.sale_detail_id = sd.id
        )
        and pu.status = 'sold'
        and clock_timestamp() <= s.created_at + interval '24 hours'
      ) as can_return,
      (
        not exists (
          select 1
          from public.returns r
          where r.sale_detail_id = sd.id
        )
        and pu.status = 'sold'
        and clock_timestamp() <= s.created_at + interval '24 hours'
        and not exists (
          select 1
          from public.returns r
          where r.replacement_sale_detail_id = sd.id
        )
        and s.payment_method is not null
      ) as can_refund,
      (
        select jsonb_build_object(
          'id', r.id,
          'type', r.type,
          'reason', r.reason,
          'note', r.note,
          'created_at', r.created_at,
          'profile_name', coalesce(rp.full_name, '—'),
          'replacement_unit_id', ru.id,
          'replacement_unit_code', left(ru.id::text, 8),
          'replacement_product_name', rproduct.name,
          'replacement_color', rproduct.color,
          'replacement_size', rproduct.size
        )
        from public.returns r
        left join public.profiles rp on rp.id = r.profile_id
        left join public.sale_details rsd on rsd.id = r.replacement_sale_detail_id
        left join public.product_units ru on ru.id = rsd.product_unit_id
        left join public.products rproduct on rproduct.id = ru.product_id
        where r.sale_detail_id = sd.id
      ) as return_info,
      (
        select jsonb_build_object(
          'unit_id', ru.id,
          'unit_code', left(ru.id::text, 8),
          'product_name', rproduct.name,
          'color', rproduct.color,
          'size', rproduct.size
        )
        from public.returns r
        join public.sale_details rsd on rsd.id = r.sale_detail_id
        join public.product_units ru on ru.id = rsd.product_unit_id
        join public.products rproduct on rproduct.id = ru.product_id
        where r.replacement_sale_detail_id = sd.id
      ) as replaced_info
    where sd.id is not null
  ) lf on true
  where s.id = p_sale_id
  group by
    s.id,
    s.created_at,
    s.profile_id,
    pr.full_name,
    s.payment_method,
    s.total_amount;
end;
$$;

revoke all on function public.get_sale_detail (uuid)
from
  public,
  anon;

grant
execute on function public.get_sale_detail (uuid) to authenticated;

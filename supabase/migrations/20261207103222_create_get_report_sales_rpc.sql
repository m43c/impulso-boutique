create or replace function public.get_report_sales (
  p_from timestamptz default null,
  p_to timestamptz default null,
  p_profile_ids uuid[] default null,
  p_payment_methods text[] default null,
  p_page_index integer default 0,
  p_page_size integer default 15
) returns table (
  sale_id uuid,
  created_at timestamptz,
  profile_id uuid,
  seller_name text,
  payment_method public.payment_type,
  total_amount decimal(10, 2),
  refunded_amount decimal(10, 2),
  net_amount decimal(10, 2),
  total_count bigint,
  totals jsonb
) language plpgsql security definer
set
  search_path = public as $$
declare
  v_page_size integer;
  v_page_index integer;
begin
  if not public.is_admin () then
    raise exception 'Solo administradores pueden consultar el reporte de ventas'
      using errcode = '42501';
  end if;

  if p_from is not null and p_to is not null and p_from >= p_to then
    raise exception 'El rango de fechas no es válido'
      using errcode = '22023';
  end if;

  v_page_size := least(greatest(coalesce(p_page_size, 15), 1), 5000);
  v_page_index := greatest(coalesce(p_page_index, 0), 0);

  return query
  with filtered as (
    select
      s.id as sale_id,
      s.created_at,
      s.profile_id,
      coalesce(pr.full_name, '—') as seller_name,
      s.payment_method,
      s.total_amount,
      (
        select coalesce(sum(sd4.unit_price), 0)::decimal(10, 2)
        from public.sale_details sd4
        join public.returns r4 on r4.sale_detail_id = sd4.id
        where sd4.sale_id = s.id
          and r4.type = 'refund'
      ) as refunded_amount
    from public.sales s
    left join public.profiles pr on pr.id = s.profile_id
    where (p_from is null or s.created_at >= p_from)
      and (p_to is null or s.created_at < p_to)
      and (
        p_profile_ids is null
        or cardinality(p_profile_ids) = 0
        or s.profile_id = any(p_profile_ids)
      )
      and (
        p_payment_methods is null
        or cardinality(p_payment_methods) = 0
        or coalesce(s.payment_method::text, 'cambio') = any(p_payment_methods)
      )
  ),
  totals as (
    select
      count(*) filter (
        where f.payment_method is not null
      )::bigint as sales_count,
      coalesce(
        sum(f.total_amount) filter (where f.payment_method is not null),
        0
      )::decimal(10, 2) as charged_amount,
      coalesce(
        sum(f.refunded_amount) filter (where f.payment_method is not null),
        0
      )::decimal(10, 2) as refunded_amount
    from filtered f
  ),
  base as (
    select
      f.*,
      (f.total_amount - f.refunded_amount)::decimal(10, 2) as net_amount,
      count(*) over () as total_count
    from filtered f
  ),
  page_rows as (
    select b.*
    from base b
    order by b.created_at desc nulls last, b.sale_id asc
    offset v_page_index * v_page_size
    limit v_page_size
  )
  select
    pr.sale_id,
    pr.created_at,
    pr.profile_id,
    pr.seller_name,
    pr.payment_method,
    pr.total_amount,
    pr.refunded_amount,
    pr.net_amount,
    pr.total_count,
    jsonb_build_object(
      'sales_count', t.sales_count,
      'charged_amount', t.charged_amount,
      'refunded_amount', t.refunded_amount,
      'net_amount', (t.charged_amount - t.refunded_amount)
    ) as totals
  from page_rows pr
  cross join totals t;
end;
$$;

revoke all on function public.get_report_sales (
  timestamptz,
  timestamptz,
  uuid[],
  text[],
  integer,
  integer
)
from
  public,
  anon;

grant
execute on function public.get_report_sales (
  timestamptz,
  timestamptz,
  uuid[],
  text[],
  integer,
  integer
) to authenticated;

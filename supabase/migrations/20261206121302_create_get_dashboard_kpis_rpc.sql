create or replace function public.get_dashboard_kpis (
  p_from timestamptz,
  p_to timestamptz,
  p_profile_id uuid default null
) returns table (
  sales_amount decimal(10, 2),
  sales_count bigint,
  avg_sale_amount decimal(10, 2),
  cash_amount decimal(10, 2),
  qr_amount decimal(10, 2),
  refunds_amount decimal(10, 2)
) language plpgsql security definer
set
  search_path = public as $$
declare
  v_is_admin boolean;
  v_sales_amount decimal(10, 2) := 0;
  v_sales_count bigint := 0;
  v_cash_amount decimal(10, 2) := 0;
  v_qr_amount decimal(10, 2) := 0;
  v_refunds_amount decimal(10, 2);
begin
  if not public.is_admin_or_cashier () then
    raise exception 'Solo administradores y cajeros pueden consultar los indicadores'
      using errcode = '42501';
  end if;

  v_is_admin := public.is_admin ();

  if not v_is_admin then
    p_profile_id := auth.uid ();

    if p_profile_id is null then
      raise exception 'No autorizado' using errcode = '42501';
    end if;
  end if;

  select
    coalesce(sum(s.total_amount) filter (where s.payment_method is not null), 0),
    count(*) filter (where s.payment_method is not null),
    coalesce(sum(s.total_amount) filter (where s.payment_method = 'cash'), 0),
    coalesce(sum(s.total_amount) filter (where s.payment_method = 'qr_transfer'), 0)
  into v_sales_amount, v_sales_count, v_cash_amount, v_qr_amount
  from public.sales s
  where (p_from is null or s.created_at >= p_from)
    and (p_to is null or s.created_at < p_to)
    and (p_profile_id is null or s.profile_id = p_profile_id);

  if v_is_admin then
    select coalesce(sum(sd.unit_price), 0)
    into v_refunds_amount
    from public.returns r
    join public.sale_details sd on sd.id = r.sale_detail_id
    join public.sales s on s.id = sd.sale_id
    where r.type = 'refund'
      and s.payment_method is not null
      and (p_from is null or r.created_at >= p_from)
      and (p_to is null or r.created_at < p_to)
      and (p_profile_id is null or s.profile_id = p_profile_id);
  else
    v_refunds_amount := null;
  end if;

  return query
  select
    v_sales_amount,
    v_sales_count,
    case
      when v_sales_count = 0 then 0::decimal(10, 2)
      else (v_sales_amount / v_sales_count)::decimal(10, 2)
    end,
    v_cash_amount,
    v_qr_amount,
    v_refunds_amount;
end;
$$;

revoke all on function public.get_dashboard_kpis (timestamptz, timestamptz, uuid)
from
  public,
  anon;

grant
execute on function public.get_dashboard_kpis (timestamptz, timestamptz, uuid) to authenticated;

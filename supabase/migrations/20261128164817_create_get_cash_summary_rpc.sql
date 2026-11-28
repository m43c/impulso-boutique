create or replace function public.get_cash_summary () returns table (
  period_start timestamptz,
  opening_cash decimal(10, 2),
  cash_sales decimal(10, 2),
  cash_refunds decimal(10, 2),
  cash_deposits decimal(10, 2),
  cash_withdrawals decimal(10, 2),
  expected_cash decimal(10, 2),
  qr_sales decimal(10, 2),
  qr_refunds decimal(10, 2),
  has_activity boolean,
  last_closing_at timestamptz
) language plpgsql security definer
set
  search_path = public as $$
declare
  v_period_start timestamptz;
  v_opening_cash decimal(10, 2) := 0;
  v_cash_sales decimal(10, 2) := 0;
  v_cash_refunds decimal(10, 2) := 0;
  v_cash_deposits decimal(10, 2) := 0;
  v_cash_withdrawals decimal(10, 2) := 0;
  v_qr_sales decimal(10, 2) := 0;
  v_qr_refunds decimal(10, 2) := 0;
  v_has_activity boolean := false;
begin
  if not public.is_admin_or_cashier () then
    raise exception 'Solo administradores y cajeros pueden consultar la caja'
      using errcode = '42501';
  end if;

  select c.created_at, c.counted_cash
    into v_period_start, v_opening_cash
    from public.cash_closings c
   order by c.created_at desc
   limit 1;

  if not found then
    v_period_start := null;
    v_opening_cash := 0;
  end if;

  select coalesce(sum(s.total_amount), 0)
    into v_cash_sales
    from public.sales s
   where s.payment_method = 'cash'
     and (v_period_start is null or s.created_at >= v_period_start);

  select coalesce(sum(s.total_amount), 0)
    into v_qr_sales
    from public.sales s
   where s.payment_method = 'qr_transfer'
     and (v_period_start is null or s.created_at >= v_period_start);

  select coalesce(sum(sd.unit_price), 0)
    into v_cash_refunds
    from public.returns r
    join public.sale_details sd on sd.id = r.sale_detail_id
    join public.sales s on s.id = sd.sale_id
   where r.type = 'refund'
     and s.payment_method = 'cash'
     and (v_period_start is null or r.created_at >= v_period_start);

  select coalesce(sum(sd.unit_price), 0)
    into v_qr_refunds
    from public.returns r
    join public.sale_details sd on sd.id = r.sale_detail_id
    join public.sales s on s.id = sd.sale_id
   where r.type = 'refund'
     and s.payment_method = 'qr_transfer'
     and (v_period_start is null or r.created_at >= v_period_start);

  select coalesce(sum(m.amount), 0)
    into v_cash_deposits
    from public.cash_moves m
   where m.type = 'deposit'
     and (v_period_start is null or m.created_at >= v_period_start);

  select coalesce(sum(m.amount), 0)
    into v_cash_withdrawals
    from public.cash_moves m
   where m.type = 'withdrawal'
     and (v_period_start is null or m.created_at >= v_period_start);

  select (
      exists (
        select 1
        from public.sales s
        where v_period_start is null or s.created_at >= v_period_start
      )
      or exists (
        select 1
        from public.returns r
        where v_period_start is null or r.created_at >= v_period_start
      )
      or exists (
        select 1
        from public.cash_moves m
        where v_period_start is null or m.created_at >= v_period_start
      )
    )
    into v_has_activity;

  return query
  select
    v_period_start,
    v_opening_cash,
    v_cash_sales,
    v_cash_refunds,
    v_cash_deposits,
    v_cash_withdrawals,
    v_opening_cash + v_cash_sales - v_cash_refunds + v_cash_deposits - v_cash_withdrawals,
    v_qr_sales,
    v_qr_refunds,
    v_has_activity,
    v_period_start;
end;
$$;

revoke all on function public.get_cash_summary ()
from
  public,
  anon;

grant
execute on function public.get_cash_summary () to authenticated;

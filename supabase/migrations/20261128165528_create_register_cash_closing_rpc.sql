create or replace function public.register_cash_closing (
  p_counted_cash decimal(10, 2),
  p_expected_cash decimal(10, 2),
  p_note text default null
) returns uuid language plpgsql security definer
set
  search_path = public as $$
declare
  c_cash_lock_key constant bigint := 20261128;
  v_now timestamptz;
  v_period_start timestamptz;
  v_opening_cash decimal(10, 2) := 0;
  v_cash_sales decimal(10, 2) := 0;
  v_cash_refunds decimal(10, 2) := 0;
  v_cash_deposits decimal(10, 2) := 0;
  v_cash_withdrawals decimal(10, 2) := 0;
  v_qr_sales decimal(10, 2) := 0;
  v_qr_refunds decimal(10, 2) := 0;
  v_expected_cash decimal(10, 2);
  v_difference decimal(10, 2);
  v_note text;
  v_has_activity boolean := false;
  v_id uuid;
begin
  if not public.is_admin_or_cashier () then
    raise exception 'Solo administradores y cajeros pueden cerrar la caja'
      using errcode = '42501';
  end if;

  if p_counted_cash is null or p_counted_cash < 0 then
    raise exception 'El efectivo contado no puede ser negativo'
      using errcode = '23514';
  end if;

  perform pg_advisory_xact_lock (c_cash_lock_key);

  lock table public.sales, public.returns, public.cash_moves in share mode;

  v_now := clock_timestamp ();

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
     and (v_period_start is null or s.created_at >= v_period_start)
     and s.created_at < v_now;

  select coalesce(sum(s.total_amount), 0)
    into v_qr_sales
    from public.sales s
   where s.payment_method = 'qr_transfer'
     and (v_period_start is null or s.created_at >= v_period_start)
     and s.created_at < v_now;

  select coalesce(sum(sd.unit_price), 0)
    into v_cash_refunds
    from public.returns r
    join public.sale_details sd on sd.id = r.sale_detail_id
    join public.sales s on s.id = sd.sale_id
   where r.type = 'refund'
     and s.payment_method = 'cash'
     and (v_period_start is null or r.created_at >= v_period_start)
     and r.created_at < v_now;

  select coalesce(sum(sd.unit_price), 0)
    into v_qr_refunds
    from public.returns r
    join public.sale_details sd on sd.id = r.sale_detail_id
    join public.sales s on s.id = sd.sale_id
   where r.type = 'refund'
     and s.payment_method = 'qr_transfer'
     and (v_period_start is null or r.created_at >= v_period_start)
     and r.created_at < v_now;

  select coalesce(sum(m.amount), 0)
    into v_cash_deposits
    from public.cash_moves m
   where m.type = 'deposit'
     and (v_period_start is null or m.created_at >= v_period_start)
     and m.created_at < v_now;

  select coalesce(sum(m.amount), 0)
    into v_cash_withdrawals
    from public.cash_moves m
   where m.type = 'withdrawal'
     and (v_period_start is null or m.created_at >= v_period_start)
     and m.created_at < v_now;

  select (
      exists (
        select 1
        from public.sales s
        where (v_period_start is null or s.created_at >= v_period_start)
          and s.created_at < v_now
      )
      or exists (
        select 1
        from public.returns r
        where (v_period_start is null or r.created_at >= v_period_start)
          and r.created_at < v_now
      )
      or exists (
        select 1
        from public.cash_moves m
        where (v_period_start is null or m.created_at >= v_period_start)
          and m.created_at < v_now
      )
    )
    into v_has_activity;

  if not v_has_activity then
    raise exception 'No hay actividad desde el último cierre'
      using errcode = 'S8001';
  end if;

  v_expected_cash := v_opening_cash + v_cash_sales - v_cash_refunds + v_cash_deposits - v_cash_withdrawals;

  if p_expected_cash is null or p_expected_cash <> v_expected_cash then
    raise exception 'El efectivo esperado cambió'
      using errcode = 'S8002', detail = v_expected_cash::text;
  end if;

  v_difference := p_counted_cash - v_expected_cash;
  v_note := nullif(btrim(coalesce(p_note, '')), '');

  if v_difference <> 0 and v_note is null then
    raise exception 'La diferencia requiere una nota'
      using errcode = 'S8004';
  end if;

  insert into public.cash_closings (
    profile_id,
    period_start,
    opening_cash,
    cash_sales,
    cash_refunds,
    cash_deposits,
    cash_withdrawals,
    expected_cash,
    counted_cash,
    difference,
    qr_sales,
    qr_refunds,
    note,
    created_at
  )
  values (
    auth.uid (),
    v_period_start,
    v_opening_cash,
    v_cash_sales,
    v_cash_refunds,
    v_cash_deposits,
    v_cash_withdrawals,
    v_expected_cash,
    p_counted_cash,
    v_difference,
    v_qr_sales,
    v_qr_refunds,
    v_note,
    v_now
  )
  returning id into v_id;

  return v_id;
end;
$$;

revoke all on function public.register_cash_closing (decimal, decimal, text)
from
  public,
  anon;

grant
execute on function public.register_cash_closing (decimal, decimal, text) to authenticated;

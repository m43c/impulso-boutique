create or replace function public.register_cash_move (
  p_type public.cash_move_type,
  p_amount decimal(10, 2),
  p_note text
) returns uuid language plpgsql security definer
set
  search_path = public as $$
  declare
    c_cash_lock_key constant bigint := 20261128;
    v_note text;
    v_expected_cash decimal(10, 2);
    v_id uuid;
  begin
    if not public.is_admin_or_cashier () then
      raise exception 'Solo administradores y cajeros pueden registrar movimientos de caja'
        using errcode = '42501';
    end if;

    if p_type is null then
      raise exception 'Debe indicar el tipo de movimiento'
        using errcode = '23514';
    end if;

    if p_amount is null or p_amount <= 0 then
      raise exception 'El monto debe ser mayor a 0'
        using errcode = '23514';
    end if;

    v_note := nullif(btrim(coalesce(p_note, '')), '');

    if v_note is null then
      raise exception 'La nota es obligatoria'
        using errcode = '23514';
    end if;

    if p_type = 'withdrawal' and not public.is_admin () then
      raise exception 'Solo administradores pueden registrar retiros'
        using errcode = '42501';
    end if;

    perform pg_advisory_xact_lock (c_cash_lock_key);

    if p_type = 'withdrawal' then
      select expected_cash
        into v_expected_cash
        from public.get_cash_summary ();

      if p_amount > v_expected_cash then
        raise exception 'El retiro supera el efectivo esperado'
          using errcode = 'S8003', detail = v_expected_cash::text;
      end if;
    end if;

    insert into public.cash_moves (profile_id, type, amount, note)
    values (auth.uid (), p_type, p_amount, v_note)
    returning id into v_id;

    return v_id;
  end;
  $$;

revoke all on function public.register_cash_move (public.cash_move_type, decimal, text)
from
  public,
  anon;

grant
execute on function public.register_cash_move (public.cash_move_type, decimal, text) to authenticated;

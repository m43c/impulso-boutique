create table public.cash_closings (
  id uuid primary key default gen_random_uuid (),
  profile_id uuid not null references public.profiles (id),
  period_start timestamptz,
  opening_cash decimal(10, 2) not null,
  cash_sales decimal(10, 2) not null,
  cash_refunds decimal(10, 2) not null,
  cash_deposits decimal(10, 2) not null,
  cash_withdrawals decimal(10, 2) not null,
  expected_cash decimal(10, 2) not null,
  counted_cash decimal(10, 2) not null,
  difference decimal(10, 2) not null,
  qr_sales decimal(10, 2) not null,
  qr_refunds decimal(10, 2) not null,
  note text,
  created_at timestamptz not null default clock_timestamp(),
  constraint chk_cash_closings_counted_non_negative check (counted_cash >= 0),
  constraint chk_cash_closings_components_non_negative check (
    opening_cash >= 0
    and cash_sales >= 0
    and cash_refunds >= 0
    and cash_deposits >= 0
    and cash_withdrawals >= 0
    and qr_sales >= 0
    and qr_refunds >= 0
  ),
  constraint chk_cash_closings_expected_formula check (
    expected_cash = opening_cash + cash_sales - cash_refunds + cash_deposits - cash_withdrawals
  ),
  constraint chk_cash_closings_difference_formula check (difference = counted_cash - expected_cash),
  constraint chk_cash_closings_note_if_difference check (
    difference = 0
    or (
      note is not null
      and btrim(note) <> ''
    )
  ),
  constraint chk_cash_closings_period_order check (
    period_start is null
    or period_start < created_at
  )
);

create trigger set_cash_closings_immutable before
update
or delete on public.cash_closings for each row
execute function public.prevent_immutable_changes ();

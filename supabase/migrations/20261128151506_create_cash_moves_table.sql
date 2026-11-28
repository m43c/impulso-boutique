create type public.cash_move_type as enum('deposit', 'withdrawal');

create table public.cash_moves (
  id uuid primary key default gen_random_uuid (),
  profile_id uuid not null references public.profiles (id),
  type public.cash_move_type not null,
  amount decimal(10, 2) not null,
  note text not null,
  created_at timestamptz not null default clock_timestamp(),
  constraint chk_cash_moves_amount_positive check (amount > 0),
  constraint chk_cash_moves_note_not_blank check (btrim(note) <> '')
);

create trigger set_cash_moves_immutable before
update
or delete on public.cash_moves for each row
execute function public.prevent_immutable_changes ();

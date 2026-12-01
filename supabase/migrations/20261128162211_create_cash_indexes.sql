create index if not exists idx_cash_moves_created_at on public.cash_moves (created_at);

create index if not exists idx_cash_moves_type_created_at on public.cash_moves (type, created_at);

create index if not exists idx_cash_closings_created_at on public.cash_closings (created_at);

create index if not exists idx_returns_created_at on public.returns (created_at);

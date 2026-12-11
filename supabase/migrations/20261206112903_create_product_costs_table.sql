create table if not exists public.product_costs (
  product_id uuid primary key references public.products (id) on delete cascade,
  cost decimal(10, 2) not null,
  updated_at timestamptz not null default now(),
  constraint chk_product_costs_cost_non_negative check (cost >= 0)
);

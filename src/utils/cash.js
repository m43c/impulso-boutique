import { formatCurrency } from '@/utils/currency'

export function parseCashAmountInput(value) {
  let raw = String(value ?? '')
    .trim()
    .replace(/\s/g, '')

  if (/^\d{1,3}(\.\d{3})+(,\d*)?$/.test(raw)) {
    raw = raw.replace(/\./g, '')
  }

  raw = raw.replace(',', '.')

  if (!/^(?=.*\d)\d*(\.\d*)?$/.test(raw)) {
    return NaN
  }

  return Number(raw)
}

export function formatCashAmount(amount) {
  return formatCurrency(amount).replace(/,00$/, '')
}

const CASH_MOVE_TYPE_LABELS = {
  deposit: 'Ingreso',
  withdrawal: 'Retiro',
}

export function formatCashMoveType(type) {
  return CASH_MOVE_TYPE_LABELS[type] ?? type ?? '—'
}

export function formatCashMoveAmount(type, amount) {
  const sign = type === 'deposit' ? '+' : '−'

  return `${sign} ${formatCashAmount(amount)}`
}

export function formatCashDifference(amount) {
  const value = Number(amount ?? 0)

  if (value === 0) {
    return formatCashAmount(0)
  }

  return `${value > 0 ? '+' : '−'} ${formatCashAmount(Math.abs(value))}`
}

export function cashDifferenceClass(amount) {
  const value = Number(amount ?? 0)

  if (value > 0) {
    return 'text-emerald-500'
  }

  if (value < 0) {
    return 'text-rose-500'
  }

  return 'text-muted-foreground'
}

export function roundCashAmount(value) {
  return Math.round(Number(value ?? 0) * 100) / 100
}

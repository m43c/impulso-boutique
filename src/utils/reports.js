import { formatCount, formatPercent, formatTurnover } from '@/utils/analytics'
import { formatCurrency } from '@/utils/currency'
import { laPazDateKey, resolveLaPazDateRange, resolveLaPazDayRange } from '@/utils/date'

export const REPORT_DATE_PRESETS = [
  { value: 'today', label: 'Hoy' },
  { value: '7d', label: 'Últimos 7 días' },
  { value: '30d', label: 'Últimos 30 días' },
]

export const REPORT_PAYMENT_METHODS = [
  { value: 'cash', label: 'Efectivo' },
  { value: 'qr_transfer', label: 'QR' },
  { value: 'cambio', label: 'Cambio' },
]

export const INVENTORY_STATUS_META = {
  ok: {
    label: 'OK',
    class: 'border-emerald-500/30 bg-emerald-500/10 text-emerald-400',
  },
  low: {
    label: 'Stock bajo',
    class: 'border-amber-500/30 bg-amber-500/10 text-amber-400',
  },
  stale: {
    label: 'Sin movimiento',
    class: 'border-rose-500/30 bg-rose-500/10 text-rose-400',
  },
}

const DAY_MS = 24 * 60 * 60 * 1000

function toDate(value) {
  if (!value) {
    return null
  }

  const date = value instanceof Date ? value : new Date(value)

  return Number.isNaN(date.getTime()) ? null : date
}

export function resolveReportDateRange(dateRange, now = new Date()) {
  const preset = typeof dateRange === 'string' ? dateRange : (dateRange?.preset ?? '7d')
  const reference = toDate(now) ?? new Date()
  const normalizedRange = typeof dateRange === 'string' ? { preset } : dateRange

  if (preset === '7d') {
    return resolveLaPazDayRange(7, reference)
  }

  if (preset === '30d') {
    return resolveLaPazDayRange(30, reference)
  }

  if (preset === '24h') {
    return { from: new Date(reference.getTime() - DAY_MS), to: reference }
  }

  return resolveLaPazDateRange(normalizedRange, reference)
}

export function toReportRangeParams(dateRange, now = new Date()) {
  const { from, to } = resolveReportDateRange(dateRange, now)

  return {
    p_from: from ? from.toISOString() : null,
    p_to: to ? to.toISOString() : null,
  }
}

export function buildReportFilename(prefix, from, to) {
  const startDate = toDate(from)
  const endReference = toDate(to)
  const start = startDate ? laPazDateKey(startDate) : 'inicio'
  const end = endReference ? laPazDateKey(new Date(endReference.getTime() - 1)) : 'fin'

  return `${prefix}-${start}_${end}.csv`
}

export function formatReportReturnRate(value) {
  return formatPercent(value ?? 0)
}

export function formatReportMargin(value) {
  if (value === null || value === undefined) {
    return '—'
  }

  return formatCurrency(value)
}

export function getInventoryStatusMeta(status) {
  return INVENTORY_STATUS_META[status] ?? INVENTORY_STATUS_META.ok
}

export function formatReportTurnover(value) {
  return formatTurnover(value)
}

export function formatCostCoverage(withCost, total) {
  const covered = Number(withCost ?? 0)
  const totalCount = Number(total ?? 0)

  if (totalCount <= 0) {
    return 'Sin productos para calcular'
  }

  if (covered <= 0) {
    return 'Sin costos cargados'
  }

  if (covered >= totalCount) {
    return 'Todos los productos tienen costo'
  }

  return `${formatCount(covered)} de ${formatCount(totalCount)} productos con costo`
}

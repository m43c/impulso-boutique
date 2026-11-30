import { h } from 'vue'
import { filterFn_arrHas } from '@tanstack/vue-table'
import { Badge } from '@/components/ui/badge'
import { Tooltip, TooltipContent, TooltipTrigger } from '@/components/ui/tooltip'
import { formatDateTime } from '@/utils/date'
import {
  cashDifferenceClass,
  formatCashAmount,
  formatCashDifference,
  formatCashMoveAmount,
  formatCashMoveType,
} from '@/utils/cash'

const CASH_TYPE_STYLES = {
  deposit: 'border-emerald-500/30 bg-emerald-500/10 text-emerald-400',
  withdrawal: 'border-rose-500/30 bg-rose-500/10 text-rose-400',
}

function shortName(fullName) {
  if (!fullName) {
    return null
  }

  const parts = fullName.trim().split(/\s+/)

  if (parts.length <= 2) {
    return parts.join(' ')
  }

  return `${parts[0]} ${parts.at(-2)}`
}

function renderMoney(value) {
  return h('span', { class: 'whitespace-nowrap font-mono text-xs' }, formatCashAmount(value))
}

function renderNote(text) {
  if (!text) {
    return h(
      'span',
      { class: 'block max-w-[180px] truncate text-xs text-muted-foreground italic' },
      'Sin nota',
    )
  }

  return h(Tooltip, () => [
    h(TooltipTrigger, { asChild: true }, () =>
      h('button', { class: 'block max-w-[180px] truncate text-left text-xs' }, text),
    ),
    h(TooltipContent, () => h('p', { class: 'max-w-xs whitespace-pre-wrap break-words' }, text)),
  ])
}

function renderProfile(row) {
  const fullName = row.profile_name && row.profile_name !== '—' ? row.profile_name : null
  const displayName = shortName(fullName) ?? 'Usuario inactivo'

  return h(Tooltip, () => [
    h(TooltipTrigger, { asChild: true }, () =>
      h(
        'button',
        {
          class: [
            'block truncate text-left text-xs',
            fullName ? 'cursor-help' : 'text-muted-foreground italic',
          ],
        },
        displayName,
      ),
    ),
    h(TooltipContent, () => h('p', fullName ?? 'Usuario inactivo')),
  ])
}

export const cashMovesColumns = [
  {
    accessorKey: 'created_at',
    header: 'Fecha',
    enableGlobalFilter: false,
    meta: { skeletonClass: 'h-4 w-32', cellClass: 'max-w-[100px] text-xs' },
    cell: (info) => h('span', { class: 'whitespace-nowrap' }, formatDateTime(info.getValue())),
  },
  {
    id: 'type',
    accessorFn: (row) => row.type,
    header: 'Tipo',
    filterFn: filterFn_arrHas,
    meta: {
      headerClass: 'justify-center',
      skeletonClass: 'mx-auto h-5 w-16 rounded-full',
      cellClass: 'max-w-[90px] text-center text-xs',
    },
    cell: (info) => {
      const rawType = info.row.original.type

      return h(
        Badge,
        { variant: 'outline', class: [CASH_TYPE_STYLES[rawType] ?? '', 'text-[11px]'] },
        () => formatCashMoveType(rawType),
      )
    },
  },
  {
    accessorKey: 'amount',
    header: 'Monto',
    meta: {
      headerClass: 'justify-end',
      skeletonClass: 'ml-auto h-4 w-20',
      cellClass: 'text-right text-xs',
    },
    cell: (info) => {
      const row = info.row.original

      return h(
        'span',
        {
          class: [
            'whitespace-nowrap font-mono text-xs',
            row.type === 'deposit' ? 'text-emerald-500' : 'text-rose-500',
          ],
        },
        formatCashMoveAmount(row.type, row.amount),
      )
    },
  },
  {
    accessorKey: 'note',
    header: 'Nota',
    enableSorting: false,
    meta: {
      skeletonClass: 'h-4 w-40',
      cellClass: 'max-w-[220px] text-xs',
    },
    cell: (info) => renderNote(info.row.original.note),
  },
  {
    id: 'profile_id',
    accessorFn: (row) => row.profile_id,
    header: 'Responsable',
    filterFn: filterFn_arrHas,
    meta: { skeletonClass: 'h-4 w-20', cellClass: 'max-w-[140px] text-xs' },
    cell: (info) => renderProfile(info.row.original),
  },
]

export const cashClosingsColumns = [
  {
    accessorKey: 'created_at',
    header: 'Fecha',
    enableGlobalFilter: false,
    meta: { skeletonClass: 'h-4 w-32', cellClass: 'max-w-[130px] text-xs' },
    cell: (info) => h('span', { class: 'whitespace-nowrap' }, formatDateTime(info.getValue())),
  },
  {
    accessorKey: 'period_start',
    header: 'Período desde',
    enableSorting: false,
    enableGlobalFilter: false,
    meta: { skeletonClass: 'h-4 w-32', cellClass: 'max-w-[130px] text-xs' },
    cell: (info) => {
      const value = info.getValue()

      return h(
        'span',
        { class: ['whitespace-nowrap', value ? '' : 'text-muted-foreground italic'] },
        value ? formatDateTime(value) : 'Inicio',
      )
    },
  },
  {
    id: 'profile_id',
    accessorFn: (row) => row.profile_id,
    header: 'Responsable',
    enableSorting: false,
    filterFn: filterFn_arrHas,
    meta: { skeletonClass: 'h-4 w-28', cellClass: 'max-w-[140px] text-xs' },
    cell: (info) => renderProfile(info.row.original),
  },
  {
    accessorKey: 'expected_cash',
    header: 'Esperado',
    meta: {
      headerClass: 'justify-end',
      skeletonClass: 'ml-auto h-4 w-20',
      cellClass: 'text-right text-xs',
    },
    cell: (info) => renderMoney(info.getValue()),
  },
  {
    accessorKey: 'counted_cash',
    header: 'Contado',
    meta: {
      headerClass: 'justify-end',
      skeletonClass: 'ml-auto h-4 w-20',
      cellClass: 'text-right text-xs',
    },
    cell: (info) => renderMoney(info.getValue()),
  },
  {
    accessorKey: 'difference',
    header: 'Diferencia',
    meta: {
      headerClass: 'justify-end',
      skeletonClass: 'ml-auto h-4 w-20',
      cellClass: 'text-right text-xs',
    },
    cell: (info) => {
      const value = info.getValue()

      return h(
        'span',
        {
          class: ['whitespace-nowrap font-mono text-xs', cashDifferenceClass(value)],
        },
        formatCashDifference(value),
      )
    },
  },
  {
    accessorKey: 'note',
    header: 'Nota',
    enableSorting: false,
    meta: { skeletonClass: 'h-4 w-36', cellClass: 'max-w-[200px] text-xs' },
    cell: (info) => renderNote(info.row.original.note),
  },
]

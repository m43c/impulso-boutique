export const MAX_CSV_ROWS = 5000

const CSV_SEPARATOR = ';'
const CSV_LINE_BREAK = '\r\n'
const UTF8_BOM = '\uFEFF'
const FORMULA_PREFIX = /^[=+\-@]/

export function formatCsvNumber(value) {
  if (value === null || value === undefined || value === '') {
    return ''
  }

  const number = typeof value === 'number' ? value : Number(String(value).trim().replace(',', '.'))

  if (!Number.isFinite(number)) {
    return ''
  }

  return String(number).replace('.', ',')
}

function protectFormula(value) {
  const text = String(value)

  return FORMULA_PREFIX.test(text) ? `'${text}` : text
}

function escapeCsvCell(value, { numeric = false } = {}) {
  if (value === null || value === undefined) {
    return ''
  }

  if (numeric || typeof value === 'number') {
    return formatCsvNumber(value)
  }

  const text = protectFormula(value)

  if (
    text.includes(CSV_SEPARATOR) ||
    text.includes('"') ||
    text.includes('\n') ||
    text.includes('\r')
  ) {
    return `"${text.replace(/"/g, '""')}"`
  }

  return text
}

export function buildCsv(columns = [], rows = []) {
  const header = columns
    .map((column) => escapeCsvCell(column.header ?? column.key ?? ''))
    .join(CSV_SEPARATOR)

  const lines = rows.map((row) =>
    columns
      .map((column) => {
        const rawValue = row?.[column.key]
        const value = column.format ? column.format(rawValue, row) : rawValue

        return escapeCsvCell(value, { numeric: column.numeric })
      })
      .join(CSV_SEPARATOR),
  )

  return `${UTF8_BOM}${[header, ...lines].join(CSV_LINE_BREAK)}${CSV_LINE_BREAK}`
}

export function downloadCsv(filename, content) {
  if (!filename || typeof document === 'undefined') {
    return false
  }

  const blob = new Blob([content], { type: 'text/csv;charset=utf-8;' })
  const url = URL.createObjectURL(blob)
  const link = document.createElement('a')

  link.href = url
  link.download = filename
  link.rel = 'noopener'
  link.style.display = 'none'

  document.body.appendChild(link)
  link.click()
  document.body.removeChild(link)
  URL.revokeObjectURL(url)

  return true
}

export function exportCsv({
  filename,
  columns = [],
  rows = [],
  totalCount = null,
  limitMessage = null,
} = {}) {
  const rowCount = Array.isArray(rows) ? rows.length : 0
  const requestedCount = Number(totalCount ?? rowCount)
  const resultCount = Number.isFinite(requestedCount)
    ? Math.max(requestedCount, rowCount)
    : rowCount

  if (resultCount > MAX_CSV_ROWS) {
    return {
      ok: false,
      message:
        limitMessage ??
        `El resultado supera el máximo de ${MAX_CSV_ROWS} filas; reduce el período.`,
    }
  }

  if (rowCount === 0) {
    return { ok: false, message: 'No hay datos para exportar.' }
  }

  const content = buildCsv(columns, rows)
  const downloaded = downloadCsv(filename, content)

  if (!downloaded) {
    return { ok: false, message: 'No se pudo generar el archivo.' }
  }

  return { ok: true, message: null }
}

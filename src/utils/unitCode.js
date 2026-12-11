export const SHORT_UNIT_CODE_REGEX = /^[0-9a-f]{8}$/i
export const UNIT_UUID_REGEX = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i
export const UNIT_URL_REGEX =
  /^.*\/units\/([0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})$/i

const INVALID_CODE = '22P02'
const AMBIGUOUS_CODE = 'S6008'
const INSUFFICIENT_PRIVILEGE = '42501'

export const UNIT_CODE_FORMAT_ERROR = 'Ingresa los primeros 8 caracteres o el UUID completo.'

export function parseUnitCode(value) {
  const trimmed = String(value ?? '').trim()

  if (UNIT_URL_REGEX.test(trimmed)) {
    const [, unitId] = trimmed.match(UNIT_URL_REGEX)

    return { ok: true, code: unitId.toLowerCase(), isShort: false }
  }

  if (UNIT_UUID_REGEX.test(trimmed)) {
    return { ok: true, code: trimmed.toLowerCase(), isShort: false }
  }

  if (SHORT_UNIT_CODE_REGEX.test(trimmed)) {
    return { ok: true, code: trimmed.toLowerCase(), isShort: true }
  }

  return { ok: false, error: UNIT_CODE_FORMAT_ERROR }
}

export function getUnitCodeErrorMessage(error, fallback = 'No se pudo buscar la unidad') {
  if (!error) {
    return fallback
  }

  if (error.code === AMBIGUOUS_CODE) {
    return 'Más de una unidad coincide con ese código. Ingresa el UUID completo.'
  }

  if (error.code === INVALID_CODE) {
    return `Formato inválido. ${UNIT_CODE_FORMAT_ERROR}`
  }

  if (error.code === INSUFFICIENT_PRIVILEGE) {
    return 'No tienes permisos para buscar unidades.'
  }

  if (typeof error.message === 'string' && error.message.trim().length > 0) {
    return error.message.trim()
  }

  return fallback
}

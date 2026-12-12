import { supabase } from '@/lib/supabase'
import { getUnitCodeErrorMessage, parseUnitCode, UNIT_CODE_FORMAT_ERROR } from '@/utils/unitCode'

const NOT_FOUND_MESSAGE = 'No se encontró una unidad con ese código. Ingresa el UUID completo.'
const DEFAULT_FALLBACK = 'No se pudo buscar la unidad'
const INVALID_FORMAT = 'INVALID_FORMAT'
const NOT_FOUND = 'NOT_FOUND'

function resolveErrorMessage(error, fallbackMessage, mapError) {
  if (typeof mapError === 'function') {
    return mapError(error)
  }

  return getUnitCodeErrorMessage(error, fallbackMessage)
}

export async function resolveUnitCode(
  value,
  {
    fallbackMessage = DEFAULT_FALLBACK,
    notFoundMessage = NOT_FOUND_MESSAGE,
    invalidFormatMessage = UNIT_CODE_FORMAT_ERROR,
    mapError,
  } = {},
) {
  const parsed = parseUnitCode(value)

  if (!parsed.ok) {
    return { ok: false, code: INVALID_FORMAT, message: invalidFormatMessage }
  }

  try {
    const { data, error } = await supabase.rpc('resolve_unit_code', { p_code: parsed.code })

    if (error) {
      console.error('Error al resolver el código de unidad:', error)

      return {
        ok: false,
        code: error.code,
        message: resolveErrorMessage(error, fallbackMessage, mapError),
        error,
      }
    }

    const rows = Array.isArray(data) ? data : data ? [data] : []

    if (rows.length === 0) {
      return { ok: false, code: NOT_FOUND, message: notFoundMessage }
    }

    const unit = rows[0]

    return {
      ok: true,
      id: unit.id,
      unit,
      code: parsed.code,
      isShort: parsed.isShort,
    }
  } catch (error) {
    console.error('Error al resolver el código de unidad:', error)

    return {
      ok: false,
      code: error?.code,
      message: resolveErrorMessage(error, fallbackMessage, mapError),
      error,
    }
  }
}

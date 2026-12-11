import { supabase } from '@/lib/supabase'
import { getUnitCodeErrorMessage, parseUnitCode } from '@/utils/unitCode'

const NOT_FOUND_MESSAGE = 'No se encontró una unidad con ese código. Ingresa el UUID completo.'
const DEFAULT_FALLBACK = 'No se pudo buscar la unidad'

export async function resolveUnitCode(value, { fallbackMessage = DEFAULT_FALLBACK } = {}) {
  const parsed = parseUnitCode(value)

  if (!parsed.ok) {
    return parsed
  }

  try {
    const { data, error } = await supabase.rpc('resolve_unit_code', { p_code: parsed.code })

    if (error) {
      return {
        ok: false,
        code: error.code,
        message: getUnitCodeErrorMessage(error, fallbackMessage),
        error,
      }
    }

    const rows = Array.isArray(data) ? data : data ? [data] : []

    if (rows.length === 0) {
      return {
        ok: false,
        code: 'NOT_FOUND',
        message: NOT_FOUND_MESSAGE,
      }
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
    return {
      ok: false,
      code: error?.code,
      message: getUnitCodeErrorMessage(error, fallbackMessage),
      error,
    }
  }
}

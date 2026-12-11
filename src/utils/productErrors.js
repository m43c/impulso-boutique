const UNIQUE_VIOLATION = '23505'
const INSUFFICIENT_PRIVILEGE = '42501'
const NO_ROWS_RETURNED = 'PGRST116'
const AMBIGUOUS_COLUMN = '42702'

const INTERNAL_ERROR_CODES = new Set([
  AMBIGUOUS_COLUMN,
  '42703', // undefined_column
  '42804', // datatype_mismatch
  '42P01', // undefined_table
  '23503', // foreign_key_violation
  '23514', // check_violation
])

export function getProductErrorMessage(
  error,
  fallback = 'Ocurrió un error al procesar el producto',
) {
  if (!error) {
    return fallback
  }

  if (error.code === UNIQUE_VIOLATION) {
    const detail = error.detail || error.message || ''

    if (detail.includes('products_variant_group_color_size_uq')) {
      return 'Ya existe una variante con ese color y talla'
    }
    
    return 'Ya existe un producto idéntico y activo'
  }

  if (error.code === INSUFFICIENT_PRIVILEGE) {
    return 'No tienes permisos para realizar esta acción'
  }

  if (error.code === NO_ROWS_RETURNED) {
    return 'No se pudo completar la acción. Verifica tus permisos o que el producto aún exista'
  }

  if (INTERNAL_ERROR_CODES.has(error.code)) {
    return fallback
  }

  if (typeof error.message === 'string' && error.message.trim().length > 0) {
    return error.message
  }

  return fallback
}

const NETWORK_MESSAGE = 'Sin conexión a internet. Inténtalo de nuevo'

const FRAMEWORK_CODE_MESSAGES = {
  PGRST301: 'Tu sesión expiró. Inicia sesión nuevamente',
  PGRST302: 'Tu sesión expiró. Inicia sesión nuevamente',
}

const TECHNICAL_CODE_PATTERNS = [
  /^08/, // connection_exception
  /^22P0[1-3]$/, // invalid text representation, numeric out of range, string too long
  /^2350[23]$/, // not_null_violation, foreign_key_violation
  /^23514$/, // check_violation
  /^42/, // syntax_error_or_access_rule_violation (undefined column/table, etc.)
  /^53/, // insufficient_resources
  /^57/, // operator_intervention
  /^58/, // system_error
  /^F0/, // configuration_file_error
  /^XX/, // internal_error
  /^PGRST(?!116$)/, // PostgREST infra errors; PGRST116 = no rows
]

const DOMAIN_CODE_PATTERN = /^(S\d{4}|P0001|22023)$/

export function isNetworkError(error) {
  if (!error) {
    return false
  }

  if (error.status === 0) {
    return true
  }

  if (typeof error.code === 'string' && error.code.length > 0) {
    return false
  }

  const message = typeof error.message === 'string' ? error.message : ''

  return /failed to fetch|network|offline|fetch/i.test(message)
}

export function isTechnicalError(error) {
  const code = typeof error?.code === 'string' ? error.code : ''

  if (!code) {
    return false
  }

  return TECHNICAL_CODE_PATTERNS.some((pattern) => pattern.test(code))
}

export function isDomainErrorCode(code) {
  return typeof code === 'string' && DOMAIN_CODE_PATTERN.test(code)
}

export function resolveErrorMessage(
  error,
  { codeMessages = {}, fallback, domainCodes = [], allowDomainMessages = true } = {},
) {
  if (!error) {
    return fallback
  }

  if (isNetworkError(error)) {
    return NETWORK_MESSAGE
  }

  const code = typeof error.code === 'string' ? error.code : ''

  if (code && codeMessages[code]) {
    return codeMessages[code]
  }

  if (code && FRAMEWORK_CODE_MESSAGES[code]) {
    return FRAMEWORK_CODE_MESSAGES[code]
  }

  const message = typeof error.message === 'string' ? error.message.trim() : ''
  const isDomainCode = isDomainErrorCode(code) || domainCodes.includes(code)

  if (allowDomainMessages && message && isDomainCode) {
    return message
  }

  return fallback
}

export { NETWORK_MESSAGE }

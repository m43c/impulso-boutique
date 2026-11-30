import { ref } from 'vue'
import { defineStore } from 'pinia'
import { supabase } from '@/lib/supabase'

export const useCashStore = defineStore('cash', () => {
  const summary = ref(null)
  const isLoadingSummary = ref(false)
  const isRegisteringMove = ref(false)
  const isRegisteringClosing = ref(false)

  async function fetchSummary() {
    isLoadingSummary.value = true

    try {
      const { data, error } = await supabase.rpc('get_cash_summary')

      if (error) {
        throw error
      }

      summary.value = Array.isArray(data) ? (data[0] ?? null) : (data ?? null)

      return summary.value
    } finally {
      isLoadingSummary.value = false
    }
  }

  async function registerCashMove({ type, amount, note }) {
    isRegisteringMove.value = true

    try {
      const { data, error } = await supabase.rpc('register_cash_move', {
        p_type: type,
        p_amount: amount,
        p_note: note,
      })

      if (error) {
        throw error
      }

      return data
    } finally {
      isRegisteringMove.value = false
    }
  }

  async function registerCashClosing({ countedCash, expectedCash, note = null }) {
    isRegisteringClosing.value = true

    try {
      const { data, error } = await supabase.rpc('register_cash_closing', {
        p_counted_cash: countedCash,
        p_expected_cash: expectedCash,
        p_note: note,
      })

      if (error) {
        throw error
      }

      return data
    } finally {
      isRegisteringClosing.value = false
    }
  }

  function clear() {
    summary.value = null
  }

  return {
    summary,
    isLoadingSummary,
    isRegisteringMove,
    isRegisteringClosing,
    fetchSummary,
    registerCashMove,
    registerCashClosing,
    clear,
  }
})

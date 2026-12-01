<script setup>
import { computed, onMounted, ref, watch } from 'vue'
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs'
import CashSummary from '@/components/cash/CashSummary.vue'
import CashHistory from '@/components/cash/history/CashHistory.vue'
import CashMoveModal from '@/components/cash/moves/CashMoveModal.vue'
import CashClosingModal from '@/components/cash/closing/CashClosingModal.vue'
import { usePermissions } from '@/composables/usePermissions'
import { useCashStore } from '@/stores/cash'
import { getCashErrorMessage } from '@/utils/cashErrors'

const cashStore = useCashStore()
const { can } = usePermissions()

const activeTab = ref('summary')
const summaryError = ref(null)
const historyRefreshToken = ref(0)

const isDepositOpen = ref(false)
const isWithdrawOpen = ref(false)
const isClosingOpen = ref(false)

const showHistory = computed(() => can('cash:view-history'))
const showTabs = computed(() => showHistory.value)
const expectedCash = computed(() => Number(cashStore.summary?.expected_cash ?? 0))

async function loadSummary() {
  summaryError.value = null

  try {
    await cashStore.fetchSummary()
  } catch (error) {
    console.error('Error al cargar el resumen de caja:', error)
    summaryError.value = getCashErrorMessage(error, 'No se pudo cargar el resumen de caja')
  }
}

onMounted(loadSummary)

watch(activeTab, (tab) => {
  if (tab === 'summary') {
    loadSummary()
  }
})

async function handleSuccess() {
  await loadSummary()
  historyRefreshToken.value++
}
</script>

<template>
  <div class="flex min-h-0 flex-1 flex-col gap-4 px-6">
    <Tabs v-model="activeTab" class="flex min-h-0 flex-1 flex-col gap-4">
      <div v-if="showTabs" class="flex items-center justify-between gap-3">
        <TabsList
          class="border-border/60 inline-flex h-auto w-full items-center justify-start gap-0 rounded-md border bg-transparent p-0.5 lg:w-auto"
        >
          <TabsTrigger
            value="summary"
            class="text-muted-foreground hover:text-foreground data-[state=active]:text-foreground dark:data-[state=active]:bg-muted flex-1 rounded px-3 py-2 text-xs font-medium transition data-[state=active]:bg-zinc-100 data-[state=active]:shadow-none lg:flex-none lg:py-1.5"
          >
            Resumen
          </TabsTrigger>
          <TabsTrigger
            value="history"
            class="text-muted-foreground hover:text-foreground data-[state=active]:text-foreground dark:data-[state=active]:bg-muted flex-1 rounded px-3 py-2 text-xs font-medium transition data-[state=active]:bg-zinc-100 data-[state=active]:shadow-none lg:flex-none lg:py-1.5"
          >
            Historial
          </TabsTrigger>
        </TabsList>
        <p v-if="activeTab === 'history'" class="text-muted-foreground hidden text-[13px] lg:block">
          Historial de caja
        </p>
      </div>
      <TabsContent
        value="summary"
        class="m-0 flex min-h-0 flex-1 flex-col overflow-hidden p-0 focus-visible:outline-none"
      >
        <CashSummary
          :summary="cashStore.summary"
          :is-loading="cashStore.isLoadingSummary"
          :error="summaryError"
          @refresh="loadSummary"
          @deposit="isDepositOpen = true"
          @withdraw="isWithdrawOpen = true"
          @close="isClosingOpen = true"
        />
      </TabsContent>
      <TabsContent
        v-if="showHistory"
        value="history"
        class="m-0 flex min-h-0 flex-1 flex-col overflow-hidden p-0 focus-visible:outline-none"
      >
        <CashHistory :refresh-token="historyRefreshToken" />
      </TabsContent>
    </Tabs>
    <!-- Deposit modal -->
    <CashMoveModal
      v-model:open="isDepositOpen"
      type="deposit"
      :expected-cash="expectedCash"
      @success="handleSuccess"
    />
    <!-- Withdrawal modal -->
    <CashMoveModal
      v-model:open="isWithdrawOpen"
      type="withdrawal"
      :expected-cash="expectedCash"
      @success="handleSuccess"
    />
    <CashClosingModal
      v-model:open="isClosingOpen"
      :expected-cash="expectedCash"
      @success="handleSuccess"
    />
  </div>
</template>

<script setup>
import { computed, onMounted, ref, watch } from 'vue'
import { useMediaQuery } from '@vueuse/core'
import { supabase } from '@/lib/supabase'
import { useServerTable } from '@/composables/useServerTable'
import CashClosingsList from '@/components/cash/closing/CashClosingsList.vue'
import CashMovesList from '@/components/cash/moves/CashMovesList.vue'
import CashHistoryKindTabs from '@/components/cash/history/CashHistoryKindTabs.vue'
import { resolveLaPazDateRange } from '@/utils/date'

const props = defineProps({
  refreshToken: { type: Number, default: 0 },
})

const activeTab = ref('closings')
const hasLoadedClosings = ref(false)
const hasLoadedMoves = ref(false)

const isDesktop = useMediaQuery('(min-width: 768px)')
const pageSize = computed(() => (isDesktop.value ? 10 : 5))
const searchDebounceMs = computed(() => (isDesktop.value ? 300 : 400))

function filterValues(state, columnId) {
  const filter = state.columnFilters?.find((item) => item.id === columnId)

  return Array.isArray(filter?.value) ? filter.value : []
}

function buildClosingsParams(state) {
  const { from, to } = resolveLaPazDateRange(state.dateRange)
  const profileIds = filterValues(state, 'profile_id')
  const sort = state.sorting?.[0]
  const sortBy = ['created_at', 'difference', 'counted_cash', 'expected_cash'].includes(sort?.id)
    ? sort.id
    : 'created_at'
  const sortDir = sort?.desc === false ? 'asc' : 'desc'

  return {
    p_search: state.search?.trim() || null,
    p_from: from ? from.toISOString() : null,
    p_to: to ? to.toISOString() : null,
    p_profile_ids: profileIds.length ? profileIds : null,
    p_sort_by: sortBy,
    p_sort_dir: sortDir,
    p_page_index: state.pageIndex,
    p_page_size: state.pageSize,
  }
}

function buildMovesParams(state) {
  const { from, to } = resolveLaPazDateRange(state.dateRange)
  const types = filterValues(state, 'type')
  const profileIds = filterValues(state, 'profile_id')
  const sort = state.sorting?.[0]
  const sortBy =
    sort?.id === 'profile_id'
      ? 'profile_name'
      : ['created_at', 'amount', 'type'].includes(sort?.id)
        ? sort.id
        : 'created_at'
  const sortDir = sort?.desc === false ? 'asc' : 'desc'

  return {
    p_search: state.search?.trim() || null,
    p_from: from ? from.toISOString() : null,
    p_to: to ? to.toISOString() : null,
    p_types: types.length ? types : null,
    p_profile_ids: profileIds.length ? profileIds : null,
    p_sort_by: sortBy,
    p_sort_dir: sortDir,
    p_page_index: state.pageIndex,
    p_page_size: state.pageSize,
  }
}

async function fetchClosingsPage(params) {
  const [pageResult, facetsResult] = await Promise.all([
    supabase.rpc('get_cash_closings_page', params),
    supabase.rpc('get_cash_closings_facets', {
      p_search: params.p_search,
      p_from: params.p_from,
      p_to: params.p_to,
      p_profile_ids: params.p_profile_ids,
    }),
  ])

  if (pageResult.error) {
    throw pageResult.error
  }

  if (facetsResult.error) {
    throw facetsResult.error
  }

  const rows = pageResult.data ?? []

  return {
    rows,
    totalCount: Number(rows[0]?.total_count ?? 0),
    facets: facetsResult.data ?? null,
  }
}

async function fetchMovesPage(params) {
  const [pageResult, facetsResult] = await Promise.all([
    supabase.rpc('get_cash_moves_page', params),
    supabase.rpc('get_cash_moves_facets', {
      p_search: params.p_search,
      p_from: params.p_from,
      p_to: params.p_to,
      p_types: params.p_types,
      p_profile_ids: params.p_profile_ids,
    }),
  ])

  if (pageResult.error) {
    throw pageResult.error
  }

  if (facetsResult.error) {
    throw facetsResult.error
  }

  const rows = pageResult.data ?? []

  return {
    rows,
    totalCount: Number(rows[0]?.total_count ?? 0),
    facets: facetsResult.data ?? null,
  }
}

const {
  rows: closingRows,
  isLoading: isLoadingClosings,
  error: closingsError,
  search: closingsSearch,
  facets: closingsFacets,
  pageCount: closingsPageCount,
  dateRange: closingsDateRange,
  sorting: closingsSorting,
  columnFilters: closingsColumnFilters,
  pageIndex: closingsPageIndex,
  load: loadClosings,
  refresh: refreshClosings,
  setSearch: setClosingsSearch,
  clearSearch: clearClosingsSearch,
  setDateRange: setClosingsDateRange,
  setSorting: setClosingsSorting,
  setColumnFilters: setClosingsColumnFilters,
  setPagination: setClosingsPagination,
} = useServerTable({
  fetcher: fetchClosingsPage,
  buildParams: buildClosingsParams,
  pageSize,
  debounceMs: searchDebounceMs,
  initialSorting: [{ id: 'created_at', desc: true }],
  initialDateRange: { preset: 'all', from: null, to: null },
  errorMessage: 'No se pudo cargar el historial de cierres',
})

const {
  rows: moveRows,
  isLoading: isLoadingMoves,
  error: movesError,
  search: movesSearch,
  facets: movesFacets,
  pageCount: movesPageCount,
  dateRange: movesDateRange,
  sorting: movesSorting,
  columnFilters: movesColumnFilters,
  pageIndex: movesPageIndex,
  load: loadMoves,
  refresh: refreshMoves,
  setSearch: setMovesSearch,
  clearSearch: clearMovesSearch,
  setDateRange: setMovesDateRange,
  setSorting: setMovesSorting,
  setColumnFilters: setMovesColumnFilters,
  setPagination: setMovesPagination,
} = useServerTable({
  fetcher: fetchMovesPage,
  buildParams: buildMovesParams,
  pageSize,
  debounceMs: searchDebounceMs,
  initialSorting: [{ id: 'created_at', desc: true }],
  initialDateRange: { preset: 'all', from: null, to: null },
  errorMessage: 'No se pudo cargar el historial de movimientos',
})

onMounted(() => {
  hasLoadedClosings.value = true
  loadClosings()
})

watch(activeTab, (tab) => {
  if (tab === 'moves' && !hasLoadedMoves.value) {
    hasLoadedMoves.value = true
    loadMoves()
  }
})

watch(
  () => props.refreshToken,
  () => {
    if (hasLoadedClosings.value) {
      refreshClosings()
    }

    if (hasLoadedMoves.value) {
      refreshMoves()
    }
  },
)
</script>

<template>
  <div class="flex min-h-0 flex-1 flex-col gap-4 overflow-y-auto pb-4 lg:overflow-hidden lg:pb-0">
    <CashClosingsList
      v-if="activeTab === 'closings'"
      :rows="closingRows"
      :is-loading="isLoadingClosings"
      :error="closingsError"
      :search="closingsSearch"
      :date-range="closingsDateRange"
      :facets="closingsFacets"
      :sorting="closingsSorting"
      :column-filters="closingsColumnFilters"
      :page-index="closingsPageIndex"
      :page-size="pageSize"
      :page-count="closingsPageCount"
      @search-input="setClosingsSearch"
      @clear-search="clearClosingsSearch"
      @refresh="refreshClosings"
      @retry="refreshClosings"
      @sorting-change="setClosingsSorting"
      @column-filters-change="setClosingsColumnFilters"
      @pagination-change="setClosingsPagination"
      @date-range-change="setClosingsDateRange"
    >
      <template #toolbar-start>
        <CashHistoryKindTabs v-model="activeTab" />
      </template>
    </CashClosingsList>
    <CashMovesList
      v-else
      :rows="moveRows"
      :is-loading="isLoadingMoves"
      :error="movesError"
      :search="movesSearch"
      :date-range="movesDateRange"
      :facets="movesFacets"
      :sorting="movesSorting"
      :column-filters="movesColumnFilters"
      :page-index="movesPageIndex"
      :page-size="pageSize"
      :page-count="movesPageCount"
      @search-input="setMovesSearch"
      @clear-search="clearMovesSearch"
      @refresh="refreshMoves"
      @retry="refreshMoves"
      @sorting-change="setMovesSorting"
      @column-filters-change="setMovesColumnFilters"
      @pagination-change="setMovesPagination"
      @date-range-change="setMovesDateRange"
    >
      <template #toolbar-start>
        <CashHistoryKindTabs v-model="activeTab" />
      </template>
    </CashMovesList>
  </div>
</template>

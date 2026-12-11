<!-- Copyright (C) 2012-2026 Zammad Foundation, https://zammad-foundation.org/ -->

<script setup lang="ts">
import { computed, onMounted, watch, toRef } from 'vue'

import { useSessionStore } from '#shared/stores/session.ts'

import { IDOIT_UP_EDIT_PERMISSION } from '#desktop/pages/ticket/components/TicketSidebar/TicketSidebarExternalReferences/TicketSidebarIdoitUp/permissions.ts'
import TicketSidebarIdoitUpContent from '#desktop/pages/ticket/components/TicketSidebar/TicketSidebarExternalReferences/TicketSidebarIdoitUp/TicketSidebarIdoitUpContent.vue'
import type { ExternalReferencesFormValues } from '#desktop/pages/ticket/components/TicketSidebar/TicketSidebarExternalReferences/types.ts'
import { usePersistentStates } from '#desktop/pages/ticket/composables/usePersistentStates.ts'
import {
  TicketSidebarScreenType,
  type TicketSidebarEmits,
  type TicketSidebarProps,
  TicketSidebarButtonBadgeType,
} from '#desktop/pages/ticket/types/sidebar.ts'
import { useThemeStore } from '#desktop/stores/theme.ts'

import TicketSidebarWrapper from '../../TicketSidebarWrapper.vue'

const props = defineProps<TicketSidebarProps>()

const { persistentStates } = usePersistentStates()

const emit = defineEmits<TicketSidebarEmits>()

const { hasPermission } = useSessionStore()

const isTicketEditable = computed(
  () =>
    (props.context.isTicketEditable?.value ?? true) && // True for ticket create screen.
    hasPermission(IDOIT_UP_EDIT_PERMISSION),
)

const isDarkMode = toRef(useThemeStore(), 'isDarkMode')

const plugin = computed(() => {
  const icon = isDarkMode.value
    ? `${props.sidebarPlugin.icon}-light`
    : `${props.sidebarPlugin.icon}-dark`

  return {
    ...props.sidebarPlugin,
    icon,
  }
})

const objectIds = computed(() => {
  if (props.context.screenType === TicketSidebarScreenType.TicketCreate)
    return (
      (props.context.formValues as ExternalReferencesFormValues).externalReferences?.idoitUp || []
    )

  return props.context.ticket?.value?.preferences?.idoit_up?.object_ids || []
})

const objectBadges = computed(() =>
  objectIds.value?.length
    ? {
        label: __('Objects'),
        type: TicketSidebarButtonBadgeType.Default,
        value: objectIds.value?.length,
      }
    : undefined,
)

const hideSidebar = computed(() => !objectIds.value?.length && !isTicketEditable.value)

if (props.context.screenType === TicketSidebarScreenType.TicketDetailView) {
  watch(
    hideSidebar,
    (value) => {
      if (value) {
        emit('hide')
      } else {
        emit('show')
      }
    },
    { immediate: true },
  )
} else {
  onMounted(() => {
    if (isTicketEditable.value) emit('show')
    else emit('hide')
  })
}
</script>

<template>
  <TicketSidebarWrapper
    :key="sidebar"
    :sidebar="sidebar"
    :sidebar-plugin="plugin"
    :selected="selected"
    :badge="objectBadges"
  >
    <TicketSidebarIdoitUpContent
      v-model="persistentStates"
      :screen-type="context.screenType"
      :ticket-id="context.ticket?.value?.id"
      :sidebar-plugin="plugin"
      :object-ids="objectIds"
      :form="context.form"
      :is-ticket-editable="isTicketEditable"
    />
  </TicketSidebarWrapper>
</template>

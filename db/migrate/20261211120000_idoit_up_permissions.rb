# Copyright (C) 2012-2026 Zammad Foundation, https://zammad-foundation.org/

class IdoitUpPermissions < ActiveRecord::Migration[8.1]
  def change
    # return if it's a new setup
    return if !Setting.exists?(name: 'system_init_done')

    add_permissions
    grant_editor_to_agent_roles
  end

  private

  def add_permissions
    Permission.create_if_not_exists(
      name:        'idoit_up',
      label:       'i-doit up',
      description: 'Access to the i-doit up ticket sidebar.',
      preferences: {
        prio:     1533,
        disabled: true,
      }
    )
    Permission.create_if_not_exists(
      name:        'idoit_up.editor',
      label:       'i-doit up Editor',
      description: 'See and link i-doit up objects in the ticket sidebar.',
      preferences: { prio: 1535 }
    )
    Permission.create_if_not_exists(
      name:        'idoit_up.reader',
      label:       'i-doit up Reader',
      description: 'See i-doit up objects in the ticket sidebar, without linking them.',
      preferences: { prio: 1537 }
    )
  end

  # Agents kept the sidebar they had before.
  def grant_editor_to_agent_roles
    Role
      .joins(:permissions)
      .where(permissions: { name: 'ticket.agent' })
      .each { |role| role.permission_grant('idoit_up.editor') }
  end
end

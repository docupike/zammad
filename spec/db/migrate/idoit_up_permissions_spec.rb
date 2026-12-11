# Copyright (C) 2012-2026 Zammad Foundation, https://zammad-foundation.org/

require 'rails_helper'

RSpec.describe IdoitUpPermissions, type: :db_migration do
  let(:role)             { create(:role, permission_names:) }
  let(:permission_names) { %w[report] }

  before do
    Permission.where(name: %w[idoit_up.editor idoit_up.reader idoit_up]).destroy_all
    role
  end

  it 'adds the permissions' do
    expect { migrate }
      .to change { Permission.where(name: %w[idoit_up idoit_up.editor idoit_up.reader]).count }
      .from(0).to(3)
  end

  context 'when the role has agent tickets' do
    let(:permission_names) { %w[ticket.agent] }

    it 'grants the editor permission' do
      migrate

      expect(role.reload.permissions.pluck(:name)).to include('idoit_up.editor')
    end
  end

  context 'when the role has no agent tickets' do
    let(:permission_names) { %w[ticket.customer] }

    it 'grants no i-doit up permission' do
      migrate

      expect(role.reload.permissions.pluck(:name)).not_to include('idoit_up.editor', 'idoit_up.reader')
    end
  end
end

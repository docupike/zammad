# Copyright (C) 2012-2026 Zammad Foundation, https://zammad-foundation.org/

require 'rails_helper'

RSpec.describe 'Integration::IdoitUp', type: :request do
  let(:agent)                  { create(:agent, groups: Group.all) }
  let(:reader)                 { create(:user, roles: [create(:role, permission_names: %w[ticket.agent idoit_up.reader])], groups: Group.all) }
  let(:agent_without_idoit_up) { create(:user, roles: [create(:role, permission_names: %w[ticket.agent])], groups: Group.all) }
  let(:admin)                  { create(:admin) }
  let(:customer_reader)        { create(:customer, roles: [Role.find_by(name: 'Customer'), create(:role, permission_names: %w[idoit_up.reader])]) }
  let(:customer_editor)        { create(:customer, roles: [Role.find_by(name: 'Customer'), create(:role, permission_names: %w[idoit_up.editor])]) }
  let(:ticket)                 { create(:ticket, group: Group.first) }

  let(:idoit_up_config) do
    {
      api_token:  'test-token',
      endpoint:   'https://idoit-up.example.com',
      verify_ssl: false,
    }
  end

  before do
    Setting.set('idoit_up_integration', true)
    Setting.set('idoit_up_config', idoit_up_config)
  end

  describe 'POST /api/v1/integration/idoit_up/verify' do
    context 'when authenticated as admin' do
      before { authenticated_as(admin) }

      it 'calls IdoitUp.verify and returns ok on success', :aggregate_failures do
        allow(IdoitUp).to receive(:verify).and_return({ 'result' => [] })

        post '/api/v1/integration/idoit_up/verify',
             params: { api_token: 'token', endpoint: 'https://example.com' },
             as:     :json

        expect(response).to have_http_status(:ok)
        expect(response.parsed_body['result']).to eq('ok')
        expect(IdoitUp).to have_received(:verify).with('token', 'https://example.com', verify_ssl: nil, user: admin)
      end

      it 'returns failed when IdoitUp.verify raises', :aggregate_failures do
        allow(IdoitUp).to receive(:verify).and_raise('connection refused')

        post '/api/v1/integration/idoit_up/verify',
             params: { api_token: 'bad', endpoint: 'https://example.com' },
             as:     :json

        expect(response).to have_http_status(:ok)
        expect(response.parsed_body['result']).to eq('failed')
        expect(response.parsed_body['message']).to include('connection refused')
      end
    end

    context 'when unauthenticated' do
      it 'is forbidden' do
        post '/api/v1/integration/idoit_up/verify', as: :json
        expect(response).to have_http_status(:forbidden)
      end
    end
  end

  describe 'POST /api/v1/integration/idoit_up' do
    before { authenticated_as(agent) }

    it 'queries objects and returns ok', :aggregate_failures do
      allow(IdoitUp).to receive(:query).and_return({ 'result' => [] })

      post '/api/v1/integration/idoit_up',
           params: { method: 'cmdb.objects', filter: { ids: ['abc'] } },
           as:     :json

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body['result']).to eq('ok')
    end

    context 'when the agent may only read i-doit up' do
      before { authenticated_as(reader) }

      it 'queries objects' do
        allow(IdoitUp).to receive(:query).and_return({ 'result' => [] })

        post '/api/v1/integration/idoit_up', params: { method: 'cmdb.objects' }, as: :json

        expect(response).to have_http_status(:ok)
      end
    end

    context 'when the agent has no i-doit up permission' do
      before { authenticated_as(agent_without_idoit_up) }

      it 'is forbidden' do
        post '/api/v1/integration/idoit_up', params: { method: 'cmdb.objects' }, as: :json

        expect(response).to have_http_status(:forbidden)
      end
    end

    context 'when a customer may read i-doit up' do
      before { authenticated_as(customer_reader) }

      it 'queries objects' do
        allow(IdoitUp).to receive(:query).and_return({ 'result' => [] })

        post '/api/v1/integration/idoit_up', params: { method: 'cmdb.objects' }, as: :json

        expect(response).to have_http_status(:ok)
      end
    end

    context 'when a customer has no i-doit up permission' do
      before { authenticated_as(create(:customer)) }

      it 'is forbidden' do
        post '/api/v1/integration/idoit_up', params: { method: 'cmdb.objects' }, as: :json

        expect(response).to have_http_status(:forbidden)
      end
    end
  end

  describe 'POST /api/v1/integration/idoit_up_ticket_update' do
    before { authenticated_as(agent) }

    it 'stores object_ids on ticket preferences', :aggregate_failures do
      post '/api/v1/integration/idoit_up_ticket_update',
           params: { ticket_id: ticket.id, object_ids: %w[obj1 obj2] },
           as:     :json

      expect(response).to have_http_status(:ok)
      expect(ticket.reload.preferences[:idoit_up][:object_ids]).to eq(%w[obj1 obj2])
    end

    it 'deduplicates object_ids' do
      post '/api/v1/integration/idoit_up_ticket_update',
           params: { ticket_id: ticket.id, object_ids: %w[obj1 obj1 obj2] },
           as:     :json

      expect(ticket.reload.preferences[:idoit_up][:object_ids]).to eq(%w[obj1 obj2])
    end

    context 'when the agent may only read i-doit up' do
      before { authenticated_as(reader) }

      it 'is forbidden and keeps the objects', :aggregate_failures do
        post '/api/v1/integration/idoit_up_ticket_update',
             params: { ticket_id: ticket.id, object_ids: %w[obj1] },
             as:     :json

        expect(response).to have_http_status(:forbidden)
        expect(ticket.reload.preferences[:idoit_up]).to be_nil
      end
    end

    context 'when a customer may edit i-doit up' do
      let(:ticket) { create(:ticket, group: Group.first, customer: customer_editor) }

      before { authenticated_as(customer_editor) }

      it 'stores object_ids on their own ticket', :aggregate_failures do
        post '/api/v1/integration/idoit_up_ticket_update',
             params: { ticket_id: ticket.id, object_ids: %w[obj1] },
             as:     :json

        expect(response).to have_http_status(:ok)
        expect(ticket.reload.preferences[:idoit_up][:object_ids]).to eq(%w[obj1])
      end
    end
  end
end

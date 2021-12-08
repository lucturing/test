require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::InternalAdjustment do
  let(:admin) { create(:admin) }
  let(:account) { create(:account) }
  let(:internal_account) { create(:internal_account) }

  let(:context) { { current_admin: admin } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  let!(:adj) do
    create(
      :internal_adjustment,
      from: account,
      to: internal_account,
      amount_in_cents: 3000,
      creator: Admin.system_account,
      processing_completed_at: Time.current
    )
  end

  let(:resolve) { subject.resolve(internal_adjustment_id: adj.id) }

  let!(:adj2) do
    create(
      :internal_adjustment,
      from: account,
      to: internal_account,
      amount_in_cents: 3000,
      creator: Admin.system_account,
      created_at: 1.years.ago,
      processing_completed_at: 1.years.ago
    )
  end

  describe '#resolve' do
    context 'without an authenticated admin' do
      it 'returns an empty response' do
        r =
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve(internal_adjustment_id: adj.id)
        expect(r).to eq ::InternalAdjustment.none
      end
    end

    context 'with an authenticated admin' do
      it 'returns the internal adjustment' do
        expect(resolve).to eq adj
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
      query adminInternalAdjustment($internalAdjustmentId: ID!) {
        adminInternalAdjustment(internalAdjustmentId: $internalAdjustmentId) {
          id
        }
      }
      GRAPHQL

    context 'payments' do
      let(:response) do
        query(
          query_string,
          variables: {
            internal_adjustment_id: adj.id
          },
          context: context
        )
      end

      it 'should return the expected response' do
        expect(response.data['adminInternalAdjustment']['id']).to eq adj.id.to_s
      end
    end
  end
end

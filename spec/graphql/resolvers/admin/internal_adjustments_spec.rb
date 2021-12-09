require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::InternalAdjustments do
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
        r = described_class.new(object: nil, context: {}, field: nil).resolve
        expect(r.internal_adjustments).to eq ::InternalAdjustment.none
        expect(r.page_count).to eq 1
      end
    end

    context 'with an authenticated admin' do
      it 'returns the payments for the account with valid arguments' do
        r = subject.resolve(account_id: account.id)
        expect(r.internal_adjustments.to_a).to eq [adj, adj2]
        expect(r.page_count).to eq 1
      end

      it 'returns ias between a given date range' do
        r =
          subject.resolve(
            account_id: account.id,
            start_date: 2.years.ago.to_s,
            end_date: 6.months.ago.to_s
          )
        expect(r.internal_adjustments.to_a).to eq [adj2]
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
      query adminInternalAdjustments($accountId: ID!) {
        adminInternalAdjustments(accountId: $accountId) {
          internalAdjustments {
            id
          }
        }
      }
      GRAPHQL

    context 'payments' do
      let(:response) do
        query(
          query_string,
          variables: {
            account_id: account.id
          },
          context: context
        )
      end

      it 'should return the expected response' do
        expect(
          response.data['adminInternalAdjustments']['internalAdjustments']
        ).to eq([{ 'id' => adj.id.to_s }, { 'id' => adj2.id.to_s }])
      end
    end
  end
end

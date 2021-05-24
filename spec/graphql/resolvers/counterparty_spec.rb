require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Counterparty do
  let!(:user) { create(:user) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let!(:counterparty) do
    create(:counterparty, creator_id: user.id, name: 'Blort')
  end
  let!(:deleted_counterparty) do
    create(
      :counterparty,
      creator_id: user.id,
      name: 'Lerp',
      deleted_at: Time.now.utc,
      deleted_by_id: user.id
    )
  end

  before do
    AccessibleCounterparty.create(
      user: user, counterparty: counterparty, added_by_id: user.id
    )
    AccessibleCounterparty.create(
      user: user, counterparty: deleted_counterparty, added_by_id: user.id
    )
  end

  context 'user is not signed in' do
    let(:ctx) { { current_user: nil } }

    it 'returns zilch' do
      expect(subject.resolve(id: counterparty.id)).to be nil
    end
  end

  context 'with an authenticated user' do
    it 'returns requested counterparty for the current user' do
      expect(subject.resolve(id: counterparty.id)).to eq counterparty
      expect(subject.resolve(id: deleted_counterparty.id)).to eq nil
    end
  end

  describe 'integration' do
    let(:query_string) do
      <<-GRAPHQL
        query counterparty($id: ID!) {
          counterparty(id: $id) {
            id
            name
            balances {
              currentBalance
              availableBalance
              lastUpdatedAt
            }
          }
        }
      GRAPHQL
    end

    let(:response) do
      query(query_string, variables: { id: counterparty.id }, context: ctx)
    end
    let(:updated_at) { 5.minutes.ago }

    before do
      allow_any_instance_of(Counterparty).to receive(:balances).and_return(
        OpenStruct.new(
          current_balance: 10_000,
          available_balance: 9000,
          last_updated_at: updated_at
        )
      )
    end

    it 'should return the expected response' do
      cp = response.data['counterparty']
      expect(cp['id']).to eq counterparty.id.to_s
      expect(cp['balances']).to eq (
           {
             'currentBalance' => 10_000,
             'availableBalance' => 9000,
             'lastUpdatedAt' => updated_at.iso8601
           }
         )
    end
  end
end

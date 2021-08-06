require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Counterparties do
  let!(:user) { create(:user) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let!(:counterparty) do
    create(:counterparty, creator_id: user.id, name: 'Hooah')
  end
  let!(:wire_counterparty) do
    create(
      :counterparty,
      payment_method: :wire,
      creator_id: user.id,
      name: 'Heeah'
    )
  end
  let!(:deleted_counterparty) do
    create(
      :counterparty,
      creator_id: user.id,
      name: 'Hooah',
      deleted_at: Time.now.utc,
      deleted_by_id: user.id
    )
  end

  context 'user is not signed in' do
    let(:ctx) { { current_user: nil } }

    it 'returns an error response' do
      expect(subject.resolve).to eq Counterparty.none
    end
  end

  context 'filtering by payment method' do
    it 'returns ach counterparties by default' do
      expect(subject.resolve).to eq [counterparty]
    end

    it 'returns wire counterparties when specified' do
      expect(subject.resolve(payment_method: 'wire')).to eq [wire_counterparty]
    end
  end

  context 'with an authenticated user' do
    context 'without including deleted counterparties' do
      it 'returns counterparties for the current user' do
        expect(subject.resolve).to eq [counterparty]
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query counterparties {
          counterparties(paymentMethod: ach) {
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

    context 'conversation type' do
      let(:response) { query(query_string, variables: {}, context: ctx) }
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
        cp = response.data['counterparties'][0]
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
end

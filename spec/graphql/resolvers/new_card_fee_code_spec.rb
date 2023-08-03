require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::NewCardFeeCode do
  let(:account) { create(:account) }
  let(:user) { account.users.first }

  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve(account_id: account.id)
        ).to eq 'active_replacement_fee'
      end
    end

    context 'with an authenticated user' do
      it 'returns the answer' do
        expect(subject.resolve(account_id: account.id)).to eq nil
      end

      context 'with an active card' do
        let!(:card) do
          create(:card, user: user, account: account, modality: 'physical')
        end

        it 'returns the answer' do
          allow(ENV).to receive(:fetch).with(
            'CHARGE_CARD_FEES',
            'false'
          ).and_return 'true'
          expect(
            subject.resolve(account_id: account.id)
          ).to eq 'active_replacement_fee'
        end

        it 'returns the nil code if fee charging is disabled' do
          allow(ENV).to receive(:fetch).with(
            'CHARGE_CARD_FEES',
            'false'
          ).and_return 'false'
          expect(subject.resolve(account_id: account.id)).to eq nil
        end
      end
    end
  end

  describe 'integration' do
    let!(:team) { create :team, members: [user] }
    let(:query_string) { <<-GRAPHQL }
        query newCardFeeCode($accountId: ID!) {
          newCardFeeCode(accountId: $accountId)
        }
      GRAPHQL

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
      expect(response.data['newCardFeeCode']).to eq nil
    end
  end
end

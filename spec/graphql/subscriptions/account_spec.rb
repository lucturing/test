require 'rails_helper'
include GraphQL::TestHelpers

describe Subscriptions::Account do
  let!(:user) { create :user, :with_partner }
  let(:partner) { user.onboarding_partner }
  let!(:account) { create(:account, owners: [user, partner]) }
  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '.subscribe' do
    let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

    context 'with an authenticated user' do
      let(:ctx) { { current_user: user } }

      it 'returns the users account' do
        expect(subject.subscribe(account_id: account.id)).to eq account
      end

      it 'returns nothing if account is not theirs' do
        other_account = create(:account)
        expect(subject.subscribe(account_id: other_account.id)).to be nil
      end
    end

    context 'without an authenticated user' do
      let(:ctx) { { current_user: nil } }

      it 'returns nil' do
        expect(subject.subscribe(account_id: account.id)).to be_nil
      end
    end
  end

  describe '.update' do
    let(:subscription_update) { true }
    let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

    context 'with an authenticated user' do
      let(:ctx) { { current_user: user } }

      it 'returns accounts a user has' do
        expect(subject.update(account_id: account.id)).to eq account
      end
    end

    context 'without an authenticated user' do
      let(:ctx) { { current_user: nil } }

      it 'returns nil' do
        expect(subject.update(account_id: account.id)).to be_nil
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
      subscription account($accountId: ID!) {
        account(accountId: $accountId) {
          id
          mask
          balances {
            totalBalance
            savingsBalance
            checkingBalance
            availableCheckingBalance
            billReserveTargetBalance
            billReserveBalance
          }
          cards {
            id
          }
          initiallyFundedAt
          productName
        }
      }
      GRAPHQL

    let(:ctx) do
      { current_user: user, channel: MockActionCable::MockChannel.new }
    end

    before do
      allow_any_instance_of(Accounts::BalanceUpdater).to receive(:fetch)
        .and_return(OpenStruct.new(available_balance: 0))
    end

    let(:response) do
      query(query_string, variables: { account_id: account.id }, context: ctx)
    end

    before { MockActionCable.clear_mocks }

    it 'should return the expected response' do
      expect(response.data).to eq (
           {
             'account' => {
               'id' => account.id.to_s,
               'mask' => account.mask.to_s,
               'balances' => {
                 'totalBalance' => 0,
                 'savingsBalance' => 0,
                 'checkingBalance' => 0,
                 'availableCheckingBalance' => 0,
                 'billReserveTargetBalance' => 0,
                 'billReserveBalance' => 0
               },
               'cards' => [],
               'initiallyFundedAt' => account.initially_funded_at&.iso8601,
               'productName' => account.account_application.product
             }
           }
         )
    end
  end
end

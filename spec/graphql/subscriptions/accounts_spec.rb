require 'rails_helper'
include GraphQL::TestHelpers

describe Subscriptions::Accounts do
  let!(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '.subscribe' do
    let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

    context 'with an authenticated user' do
      let(:ctx) { { current_user: user } }

      it 'returns accounts a user has' do
        expect(subject.subscribe).to contain_exactly account
      end

      it 'updates the balance on force refresh' do
        expect(Accounts::Updater).to receive(:new)
          .with(account: account, force_refresh: true) {
            instance_double(Accounts::Updater, process: true)
          }
        expect(Accounts::UpdaterJob).to receive(:perform_later).with(
          account_id: account.id
        )
        subject.subscribe(force_refresh: true)
      end
    end

    context 'without an authenticated user' do
      let(:ctx) { { current_user: nil } }

      it 'returns an empty array' do
        expect(subject.subscribe).to be_empty
      end
    end
  end

  describe '.update' do
    let(:subscription_update) { true }
    let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

    context 'with an authenticated user' do
      let(:ctx) { { current_user: user } }

      it 'returns accounts a user has' do
        expect(subject.subscribe).to contain_exactly account
      end

      it 'updates the balance on force refresh' do
        expect(Accounts::Updater).to receive(:new)
          .with(account: account, force_refresh: true) {
            instance_double(Accounts::Updater, process: true)
          }
        expect(Accounts::UpdaterJob).to receive(:perform_later).with(
          account_id: account.id
        )
        subject.subscribe(force_refresh: true)
      end
    end

    context 'without an authenticated user' do
      let(:ctx) { { current_user: nil } }

      it 'returns an empty array' do
        expect(subject.update).to be_empty
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
      subscription accounts {
        accounts {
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
          card {
            id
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
      allow_any_instance_of(Accounts::Balance).to receive(:fetch).and_return(
        OpenStruct.new(available_balance: 0)
      )
    end

    let(:response) { query(query_string, variables: {}, context: ctx) }

    before { MockActionCable.clear_mocks }

    it 'should return the expected response' do
      expect(response.data).to eq (
           {
             'accounts' => [
               {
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
                 'card' => nil,
                 'cards' => [],
                 'initiallyFundedAt' => account.initially_funded_at&.iso8601,
                 'productName' => account.account_application.product
               }
             ]
           }
         )
    end
  end
end

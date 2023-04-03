require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Accounts do
  let!(:account) { create(:account, mask: 123) }
  let!(:user) { account.users.first }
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
            .resolve
            .count
        ).to eq 0
      end
    end

    context 'with an authenticated user' do
      it 'returns accounts a user has' do
        expect(subject.resolve.to_a).to eq [account]
      end

      it 'updates the balance on force refresh' do
        expect_any_instance_of(Accounts::Updater).to receive(:process).with(
          force_refresh: true,
          balance_only: true
        )
        expect(Accounts::UpdaterJob).to receive(:perform_later).with(
          account_id: account.id
        )
        subject.resolve(force_refresh: true)
      end
    end
  end

  describe 'integration' do
    let(:query_type) { 'accounts' }
    let(:query_string) { <<-GRAPHQL }
        query accounts {
          accounts {
            id
            mask
            overAgeThreshold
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
            virtualCards {
              id
            }
            physicalCards {
              id
            }
            initiallyFundedAt
            productName
            bankClient
            teamId
            apy
            maxEarnableApy
          }
        }
      GRAPHQL

    context 'account type' do
      before do
        allow_any_instance_of(Accounts::Balance).to receive(:fetch).and_return(
          OpenStruct.new(available_balance: 0)
        )
      end

      let(:response) { query(query_string, variables: {}, context: context) }

      it 'should return the expected response' do
        expect(response.data['accounts']).to eq(
          [
            {
              'id' => account.id.to_s,
              'mask' => '0123',
              'overAgeThreshold' => false,
              'balances' => {
                'totalBalance' => 0,
                'savingsBalance' => 0,
                'checkingBalance' => 0,
                'availableCheckingBalance' => 0,
                'billReserveTargetBalance' => 0,
                'billReserveBalance' => 0
              },
              'card' => nil,
              'initiallyFundedAt' => account.initially_funded_at&.iso8601,
              'productName' => account.account_application.product,
              'bankClient' => account.bank_client,
              'virtualCards' => [],
              'physicalCards' => [],
              'teamId' => account.team.id.to_s,
              'apy' => account.apy.round(2).to_s,
              'maxEarnableApy' => account.max_earnable_apy.round(2).to_s
            }
          ]
        )
      end
    end
  end
end

require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Account do
  let!(:account) { create(:account) }
  let!(:user) { account.users.first }
  let!(:partner) { account.users.last }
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
            .resolve(id: account.id)
        ).to eq nil
      end
    end

    context 'with an authenticated user' do
      it 'returns the account if a user has access' do
        expect(subject.resolve(id: account.id)).to eq account
      end

      it 'updates the balance on force refresh' do
        expect_any_instance_of(Accounts::Updater).to receive(:process)
        expect(Accounts::UpdaterJob).to receive(:perform_later).with(
          account_id: account.id
        )
        subject.resolve(id: account.id, force_refresh: true)
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query account($id: ID!) {
          account(id: $id) {
            id
            apy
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
            hasHadBill
            hasHadGoal
            hasHadTransfer
            virtualCards {
              id
            }
            initiallyFundedAt
            productName
            bankClient
            users {
              id
              firstName
              avatarColor
            }
          }
        }
      GRAPHQL

    context 'account type' do
      before do
        allow_any_instance_of(Accounts::BalanceUpdater).to receive(:fetch)
          .and_return(OpenStruct.new(available_balance: 0))
      end

      let!(:additional_user) { create(:user).tap { |u| account.users << u } }

      let(:response) do
        query(query_string, variables: { id: account.id }, context: context)
      end

      it 'should return the expected response' do
        expect(response.data['account']).to eq(
          'id' => account.id.to_s,
          'apy' => '%.2f' % account.apy,
          'mask' => account.mask.to_s,
          'balances' => {
            'totalBalance' => 0,
            'savingsBalance' => 0,
            'checkingBalance' => 0,
            'availableCheckingBalance' => 0,
            'billReserveTargetBalance' => 0,
            'billReserveBalance' => 0
          },
          'hasHadBill' => false,
          'hasHadGoal' => false,
          'hasHadTransfer' => false,
          'card' => nil,
          'initiallyFundedAt' => account.initially_funded_at&.iso8601,
          'productName' => account.account_application.product,
          'bankClient' => account.bank_client,
          'virtualCards' => [],
          'users' => [
            {
              'id' => user.id.to_s,
              'firstName' => user.first_name,
              'avatarColor' => Types::UserType::AVATAR_COLORS[:P1]
            },
            {
              'id' => partner.id.to_s,
              'firstName' => partner.first_name,
              'avatarColor' => Types::UserType::AVATAR_COLORS[:P2]
            },
            {
              'id' => additional_user.id.to_s,
              'firstName' => additional_user.first_name,
              'avatarColor' => Types::UserType::AVATAR_COLORS[:P3]
            }
          ]
        )
      end
    end
  end
end

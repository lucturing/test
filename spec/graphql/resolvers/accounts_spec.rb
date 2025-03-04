require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Accounts do
  let!(:account) { create(:account, mask: 123) }
  let!(:user) { account.users.first }
  let!(:default_card_product) { create(:card_product, primary_color: 'FFFFFF') }
  let!(:default_virtual_card_product) do
    create(:card_product, modality: 'virtual', primary_color: '000000')
  end
  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context:, field: nil)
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
        expect_any_instance_of(Accounts::Updater).to receive(:process)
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
              billReserveUnderfunded
            }
            fees {
              id
              amountInCents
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
            virtualCardIssuancesLeft
            zetaPayEligible
            isZetaPlusSubscribed
            zetaPayLimits {
              id
              amountInCents
              period
            }
            defaultPhysicalCardProduct {
              primaryColor
            }
            defaultVirtualCardProduct {
              primaryColor
            }
            billReserveOnboardingStatus
            pendingBillReserveFundingTransfer {
              id
            }
          }
        }
    GRAPHQL

    context 'account type' do
      before do
        allow_any_instance_of(Accounts::BalanceUpdater).to receive(:fetch)
          .and_return(OpenStruct.new(available_balance: 0))
        Limits::Upserter.new(limited_object: account).process
        user.update_bill_reserve_onboarding_status(account)
      end

      let(:response) { query(query_string, variables: {}, context:) }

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
                'billReserveBalance' => 0,
                'billReserveUnderfunded' => false
              },
              'fees' => [
                { 'amountInCents' => 0,
                  'id' => 'astra_ach_credit_fee_percent' },
                { 'amountInCents' => 500, 'id' => 'card_replacement_fee' },
                { 'amountInCents' => 200, 'id' => 'check_issue_fee' },
                { 'amountInCents' => 2000, 'id' => 'premium_taxes_fee' },
                { 'amountInCents' => 2000, 'id' => 'wire_fee' },
                {
                  'amountInCents' => 250,
                  'id' => 'foreign_out_of_network_atm_fee'
                },
                { 'amountInCents' => 250, 'id' => 'out_of_network_atm_fee' },
                {
                  'amountInCents' => 0,
                  'id' => 'foreign_transaction_fee_percent'
                }
              ],
              'card' => nil,
              'initiallyFundedAt' => account.initially_funded_at&.iso8601,
              'productName' => account.account_application.product,
              'bankClient' => account.bank_client,
              'virtualCards' => [],
              'physicalCards' => [],
              'teamId' => account.team.id.to_s,
              'apy' => format('%.2f', account.apy.to_s),
              'maxEarnableApy' => account.max_earnable_apy_string,
              'virtualCardIssuancesLeft' => 1,
              'zetaPayEligible' => false,
              'isZetaPlusSubscribed' => false,
              'zetaPayLimits' =>
                account
                  .limit_restrictions
                  .where(limit_type: 'zeta_pay')
                  .order(:id)
                  .map do |limit|
                    {
                      'id' => limit.id.to_s,
                      'amountInCents' => limit.amount_in_cents,
                      'period' => limit.period
                    }
                  end,
              'defaultPhysicalCardProduct' => {
                'primaryColor' => default_card_product.primary_color
              },
              'defaultVirtualCardProduct' => {
                'primaryColor' => default_virtual_card_product.primary_color
              },
              'billReserveOnboardingStatus' => ::Users::BillReserveOnboardingStatusDeriver::NO_BILLS,
              'pendingBillReserveFundingTransfer' => nil
            }
          ]
        )
      end
    end
  end
end

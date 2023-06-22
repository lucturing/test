require 'rails_helper'

RSpec.describe Counterparties::ZetaPayAccountPresenter do
  include GraphQL::TestHelpers
  let(:account) { create :account, :individual, :zeta_pay_eligible }
  let(:user) { account.primary_user }
  let(:partner) { create :user }
  let!(:joint_account) { create :account, :joint, owners: [user, partner] }

  subject { described_class.new(account: account) }

  describe '#serialization' do
    let(:query_string) { <<-GRAPHQL }
        query counterparties(
          $context: String
          $accountIds: [ID!]
          $paymentMethod: TransferPaymentType
        ) {
          counterparties(
            context: $context
            accountIds: $accountIds
            paymentMethod: $paymentMethod
          ) {
            id
            mask
            routingNumber
            balances {
              availableBalance
            }
            creator {
              id
              firstName
              lastName
              email
              accounts {
                id
                routingNumber
                rawAccountNumber
              }
            }
            accountId
            accountType
            name
            scope
            plaidInstitutionName
            plaidVerificationStatus
            logoBase64
            brandColor
            linked
            linkOffline
            transferrableType
            email
            address {
              state
              city
              streetLine1
              streetLine2
              postalCode
            }
            bankAddress {
              state
              city
              streetLine1
              streetLine2
              postalCode
            }
            bankName
            paymentMethod
            mask
            zetaContext
          }
        }
      GRAPHQL

    let(:response) do
      query(
        query_string,
        variables: {
          context: 'paysomeone',
          paymentMethod: 'zetapay'
        },
        context: {
          current_user: partner.reload
        }
      )
    end

    it 'should return the expected response' do
      puts response.errors unless response.errors.blank?
      expect(response.data['counterparties'].first).to(
        match(
          {
            'accountId' => nil,
            'accountType' => nil,
            'address' => nil,
            'bankAddress' => nil,
            'bankName' => nil,
            'brandColor' => nil,
            'balances' => nil,
            'creator' => {
              'accounts' => [],
              'email' => user.email,
              'firstName' => user.first_name,
              'id' => user.id.to_s,
              'lastName' => user.last_name
            },
            'email' => user.email,
            'id' => account.id.to_s,
            'linked' => nil,
            'linkOffline' => nil,
            'logoBase64' => nil,
            'mask' => nil,
            'name' => user.name,
            'paymentMethod' => 'zetapay',
            'plaidInstitutionName' => '',
            'plaidVerificationStatus' => nil,
            'routingNumber' => nil,
            'scope' => nil,
            'transferrableType' => 'Account',
            'zetaContext' => 'paysomeone'
          }
        )
      )
    end
  end
end

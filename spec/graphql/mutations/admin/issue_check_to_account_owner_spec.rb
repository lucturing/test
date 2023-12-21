require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::IssueCheckToAccountOwner, :include_vault_client do
  let!(:sys_admin) { create(:system_account_admin) }
  let(:admin) { create(:admin) }
  let(:user) do
    create(:user, :with_account, :with_profile).tap do |u|
      u.profile.update(
        mailing_street_address_1: u.profile.street_address_1,
        mailing_street_address_2: u.profile.street_address_2,
        mailing_city: u.profile.city,
        mailing_state: u.profile.state,
        mailing_zipcode: u.profile.zipcode
      )
    end
  end
  let(:account) do
    user.accounts.first.tap { |a| a.update(last_current_balance: 100_00) }
  end
  let(:tp_account_balance) { '100.00' }

  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:args) { { id: account.id } }

  before do
    allow_any_instance_of(Address::Verifier).to receive(:verified?) { true }
  end

  context 'admin is not signed in' do
    let(:ctx) { { current_admin: nil } }

    it 'returns an empty response' do
      expect(subject.resolve(**args)).to eq OpenStruct.new(
           account: nil,
           errors: [
             { path: %w[attributes admin], message: 'must be signed in' }
           ]
         )
    end
  end

  context 'with a valid admin' do
    let(:invalid_id) { Account.maximum(:id) ? Account.maximum(:id) + 1 : 1234 }
    it 'returns an error response if the account cant be found' do
      expect(subject.resolve(id: invalid_id)).to eq OpenStruct.new(
           account: nil,
           errors: [{ path: %w[attributes id], message: 'could not be found' }]
         )
    end

    it 'issues the check successfully' do
      allow(vault_client.account_api).to receive(:get).and_return(
        account_get_response,
        build(:api_response, body: { available_balance: '0.00' })
      )

      expect(subject.resolve(**args)).to eq OpenStruct.new(
           account: account.reload,
           errors: []
         )
      expect(account.transfers_from.check_issue.count).to eq 1
    end
  end

  describe 'integration', :include_vault_client do
    let(:query_string) { <<-GRAPHQL }
        mutation adminIssueCheckToAccountOwner($input: IssueCheckToAccountOwnerInput!) {
          adminIssueCheckToAccountOwner(input: $input) {
            account {
              id
              closeRequestedAt
              possibleCloseDate
              closedAt
              closureReason
              closer {
                id
              }
              closeRequester {
                id
              }
            }
            errors {
              path
              message
            }
          }
        }
      GRAPHQL

    context 'success' do
      before do
        allow(vault_client.account_api).to receive(:get).and_return(
          account_get_response,
          build(:api_response, body: { available_balance: '0.00' })
        )
      end
      let(:response) do
        mutation(
          query_string,
          variables: {
            input: args
          },
          context: {
            current_admin: admin
          }
        )
      end

      it 'should return the expected response' do
        puts response.errors unless response.errors.blank?
        expect(
          response.data['adminIssueCheckToAccountOwner']['errors']
        ).to eq []
      end
    end
  end
end

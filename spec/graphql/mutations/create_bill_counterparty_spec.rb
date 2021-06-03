require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreateBillCounterparty do
  let(:account) { create(:account) }
  let(:user) { account.users.first }

  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:bcp_args) do
    {
      name: 'George Washington',
      street_address_1: '1600 Pennsylvania Ave',
      street_address_2: 'Apt A',
      city: 'Washington',
      state: 'DC',
      zipcode: '20500',
      account_id: account.id,
      external_account_id: '1234'
    }
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(bcp_args)).to eq OpenStruct.new(
             bill_counterparty: nil,
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with an authenticated user' do
      it 'returns an error if the account doesnt belong to the user' do
        account2 = create(:account)
        expect(
          subject.resolve(bcp_args.merge(account_id: account2.id))
        ).to eq OpenStruct.new(
             bill_counterparty: nil,
             errors: [
               { path: %w[attributes accountId], message: 'could not be found' }
             ]
           )
      end

      context 'manual bill counterparty' do
        it 'creates a new bill counterparty when valid' do
          allow_any_instance_of(
            Vault::Interfaces::Treasury::BillCounterparty
          ).to receive(:create).and_return OpenStruct.new(
                                        data: OpenStruct.new(id: 'bp123')
                                      )

          user.set_owner_id_for_account(account, 'abc123')
          response = subject.resolve(bcp_args)
          expect(response.errors).to eq []
          bcp = response.bill_counterparty
          expect(bcp.id).to_not eq nil
          expect(bcp.name).to eq 'George Washington'
          expect(bcp.street_address_1).to eq '1600 Pennsylvania Ave'
          expect(bcp.street_address_2).to eq 'Apt A'
          expect(bcp.city).to eq 'Washington'
          expect(bcp.state).to eq 'DC'
          expect(bcp.zipcode).to eq '20500'
          expect(bcp.account).to eq account
          expect(bcp.external_account_id).to eq '1234'
          expect(bcp.payment_method).to eq 'check'
        end

        it 'creates a new bill counterparty when valid (no name)' do
          allow_any_instance_of(
            Vault::Interfaces::Treasury::BillCounterparty
          ).to receive(:create).and_return OpenStruct.new(
                                        data: OpenStruct.new(id: 'bp123')
                                      )

          user.set_owner_id_for_account(account, 'abc123')
          response = subject.resolve(bcp_args.except(:name))
          expect(response.errors).to eq []
          bcp = response.bill_counterparty
          expect(bcp.id).to_not eq nil
          expect(bcp.name).to eq nil
          expect(bcp.street_address_1).to eq '1600 Pennsylvania Ave'
          expect(bcp.street_address_2).to eq 'Apt A'
          expect(bcp.city).to eq 'Washington'
          expect(bcp.state).to eq 'DC'
          expect(bcp.zipcode).to eq '20500'
          expect(bcp.account).to eq account
          expect(bcp.external_account_id).to eq '1234'
          expect(bcp.payment_method).to eq 'check'
        end

        it 'returns errors if the creator cannot create it' do
          allow_any_instance_of(
            Vault::Interfaces::Treasury::BillCounterparty
          ).to receive(:create).and_return OpenStruct.new(
                                        data: OpenStruct.new(id: nil)
                                      )

          response = subject.resolve(bcp_args)
          expect(response.bill_counterparty).to eq nil
          expect(response.errors).to eq [
               {
                 path: %w[attributes name],
                 message: 'Could not be registered as a bill merchant'
               }
             ]
        end
      end
    end

    context 'registered bill counterparty' do
      let(:bcp_args) do
        {
          name: 'George Washington',
          account_id: account.id,
          external_account_id: '1234',
          merchant_code: 'abc123'
        }
      end

      it 'creates a new bill counterparty when valid' do
        allow_any_instance_of(
          Vault::Interfaces::Treasury::BillCounterparty
        ).to receive(:create).and_return OpenStruct.new(
                                      data: OpenStruct.new(id: 'bp123')
                                    )

        user.set_owner_id_for_account(account, 'abc123')
        response = subject.resolve(bcp_args)
        expect(response.errors).to eq []
        bcp = response.bill_counterparty
        expect(bcp.id).to_not eq nil
        expect(bcp.name).to eq 'George Washington'
        expect(bcp.account).to eq account
        expect(bcp.external_account_id).to eq '1234'
        expect(bcp.payment_method).to eq 'tracked'
      end

      it 'allows the creation of a counterparty with minimal required attributes' do
        resp = subject.resolve(name: 'My Bill', account_id: account.id)
        expect(resp.errors).to eq []
        expect(resp.bill_counterparty.id).to_not eq nil
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) do
      <<-GRAPHQL
      mutation createBillCounterparty($input: CreateBillCounterpartyInput!) {
        createBillCounterparty(input: $input) {
          billCounterparty {
            id
            name
            externalAccountId
            streetAddress1
            streetAddress2
            city
            state
            zipcode
            account {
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
    end

    let(:response) do
      mutation(
        mutation_string,
        variables: { input: bcp_args.dup }, context: ctx
      )
    end

    before do
      user.set_owner_id_for_account(account, 'p123')
      allow_any_instance_of(
        Vault::Interfaces::Treasury::BillCounterparty
      ).to receive(:create).and_return OpenStruct.new(
                                    data:
                                      OpenStruct.new(
                                        id: 'bp123', status: 'submitted'
                                      )
                                  )
    end

    it 'should return the expected response' do
      bcp = response.data.dig('createBillCounterparty', 'billCounterparty')
      expect(bcp['id']).to_not eq nil
      expect(bcp['externalAccountId']).to eq '1234'
    end
  end
end

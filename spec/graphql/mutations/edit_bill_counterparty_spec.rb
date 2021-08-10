require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::EditBillCounterparty do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:bcp) do
    create(:bill_counterparty, name: 'Verizon', creator: user, account: account)
  end
  let(:bill) do
    create(
      :bill,
      creator: user,
      bill_counterparty: bcp,
      frequency: 'monthly',
      day_one: 1.week.from_now.day,
      account: account,
      starts_on: Date.current
    )
  end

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
      bill_id: bill.id,
      email: 'george@washington.com'
    }
  end

  before do
    allow_any_instance_of(Vault::Interfaces::Treasury::BillPayment).to receive(
      :create
    ).and_return OpenStruct.new(data: OpenStruct.new(id: 'bp_1234'))
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(id: bcp.id, **bcp_args)).to eq OpenStruct.new(
             bill_counterparty: nil,
             bill: nil,
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with an authenticated user' do
      it 'returns an error if the bcp doesnt belong to the user' do
        account2 = create(:account)
        bcp.update(account_id: account2.id)
        expect(subject.resolve(id: bcp.id, **bcp_args)).to eq OpenStruct.new(
             bill_counterparty: nil,
             bill: nil,
             errors: [
               { path: %w[attributes id], message: 'could not be found' }
             ]
           )
      end

      it 'edits and registers a check bill counterparty when valid and ready' do
        allow_any_instance_of(
          Vault::Interfaces::Treasury::BillCounterparty
        ).to receive(:create).and_return OpenStruct.new(
                                      data: OpenStruct.new(id: 'bp123')
                                    )

        user.set_owner_id_for_account(account, 'abc123')
        response = subject.resolve(id: bcp.id, **bcp_args)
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
        expect(bcp.tp_id).to eq 'bp123'
        expect(response.bill.id).to eq bill.id
      end

      it 'doesnt attempt to register unless the bill counterparty is registerable' do
        allow_any_instance_of(BillCounterparty).to receive(
          :activatable?
        ).and_return false
        response = subject.resolve(id: bcp.id, **bcp_args)
        expect(response.errors).to eq []
        expect(response.bill_counterparty.tp_id).to eq nil
        expect(response.bill.id).to eq bill.id
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation editBillCounterparty($input: EditBillCounterpartyInput!) {
        editBillCounterparty(input: $input) {
          billCounterparty {
            id
            name
            email
            externalAccountId
            streetAddress1
            streetAddress2
            city
            state
            zipcode
            account {
              id
            }
            tpId
            paymentMethod
          }

          bill {
            id
          }

          errors {
            path
            message
          }
        }
      }
      GRAPHQL

    let(:response) do
      mutation(
        mutation_string,
        variables: {
          input: {
            id: bcp.id,
            **bcp_args
          }
        },
        context: ctx
      )
    end

    let(:ach_response) do
      mutation(
        mutation_string,
        variables: {
          input: {
            id: bcp.id,
            merchant_code: 'm123',
            bill_id: bill.id
          }
        },
        context: ctx
      )
    end

    before do
      user.set_owner_id_for_account(account, 'p123')
      allow_any_instance_of(
        Vault::Interfaces::Treasury::BillCounterparty
      ).to receive(:create).and_return OpenStruct.new(
                                    data:
                                      OpenStruct.new(
                                        id: 'bp123',
                                        status: 'submitted'
                                      )
                                  )
    end

    it 'should return the expected response' do
      expect(bcp.payment_method).to eq 'tracked'
      bcp2 = response.data.dig('editBillCounterparty', 'billCounterparty')
      expect(bcp2['id']).to_not eq nil
      expect(bcp2['paymentMethod']).to eq 'check'
      expect(bcp2['tpId']).to eq 'bp123'
      bill2 = response.data.dig('editBillCounterparty', 'bill')
      expect(bill2['id']).to eq bill.id.to_s
    end

    it 'updates the payment method for ach' do
      expect(bcp.payment_method).to eq 'tracked'
      bcp2 = ach_response.data.dig('editBillCounterparty', 'billCounterparty')
      expect(BillCounterparty.find(bcp2['id']).merchant_code).to eq 'm123'
      expect(bcp2['paymentMethod']).to eq 'ach'
      bill2 = response.data.dig('editBillCounterparty', 'bill')
      expect(bill2['id']).to eq bill.id.to_s
    end
  end
end

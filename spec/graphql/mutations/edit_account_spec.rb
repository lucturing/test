require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::EditAccount do
  let(:account) { create(:account, bill_reserve_target_in_cents: 5000) }
  let!(:user) { account.users.first }
  let!(:partner) { account.users.last }
  let!(:rel) { Relationship.create_couple(user: user, partner: partner) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    it 'requires an id' do
      expect { subject.resolve }.to raise_error ArgumentError
      expect { subject.resolve(id: account.id) }.to_not raise_error
    end

    it 'returns an error response if the user isnt signed in' do
      response =
        described_class.new(object: nil, field: nil, context: {}).resolve(
          id: account.id
        )
      expect(response.account).to be_nil
      expect(response.errors).to eq [
           { path: %w[attributes user], message: 'must be signed in' }
         ]
    end

    it 'returns an error response if the id cant be found' do
      expect(subject.resolve(id: 1234).errors).to eq [
           { path: %w[attributes id], message: 'could not be found' }
         ]
    end

    it 'returns an error response if the account isnt accessible to the current user' do
      user.account_ownerships.destroy_all
      expect(subject.resolve(id: account.id).errors).to eq [
           { path: %w[attributes id], message: 'could not be found' }
         ]
    end

    context 'changing the bill reserve' do
      it 'updates the bill reserve target if provided' do
        expect(account.bill_reserve_target_in_cents).to eq 5000
        subject.resolve(id: account.id, bill_reserve_target_in_cents: 1000)
        expect(account.reload.bill_reserve_target_in_cents).to eq 1000
      end

      it 'updates the bill reserve target if value is 0' do
        expect(account.bill_reserve_target_in_cents).to eq 5000
        subject.resolve(id: account.id, bill_reserve_target_in_cents: 0)
        expect(account.reload.bill_reserve_target_in_cents).to eq 0
      end

      it 'doesnt update the bill reserve target if nil is passed' do
        expect(account.bill_reserve_target_in_cents).to eq 5000
        subject.resolve(id: account.id, bill_reserve_target_in_cents: nil)
        expect(account.reload.bill_reserve_target_in_cents).to eq 5000
      end

      it 'notifies the partner when the amount is updated' do
        expect(account.bill_reserve_target_in_cents).to eq 5000
        expect(ActivityEvent).to receive(:create).with(
          event: Activity::Accounts::BillReserveChanged::EVENT,
          user: partner,
          meta: { id: account.id, async: true }
        )
        subject.resolve(id: account.id, bill_reserve_target_in_cents: 300)
      end

      it 'doesnt notify the partner when the amount isnt updated' do
        expect(account.bill_reserve_target_in_cents).to eq 5000
        expect(ActivityEvent).to_not receive(:create)
        subject.resolve(id: account.id, bill_reserve_target_in_cents: 5000)
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) do
      <<-GRAPHQL
      mutation editAccount($input: EditAccountInput!) {
        editAccount(input: $input) {
          account {
            id
            balances {
              billReserveTargetBalance
            }
          }
        }
      }
      GRAPHQL
    end

    let(:response) do
      mutation(
        mutation_string,
        variables: {
          input: { id: account.id, bill_reserve_target_in_cents: 200 }
        },
        context: ctx
      )
    end

    it 'should return the expected response' do
      allow_any_instance_of(Account).to receive(
        :raw_balance_data
      ).and_return OpenStruct.new(current_balance: 0, available_balance: 0)
      acct = response.data.dig('editAccount', 'account')
      expect(acct).to be_present
      expect(acct['id']).to eq account.id.to_s
      expect(acct['balances']['billReserveTargetBalance']).to eq 200
    end
  end
end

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
        described_class
          .new(object: nil, field: nil, context: {})
          .resolve(id: account.id)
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

    context 'changing the accounts zeta pay eligibility' do
      it 'updates the accounts zeta pay eligibility if provided' do
        expect {
          subject.resolve(id: account.id, zeta_pay_eligible: true)
        }.to change { account.reload.zeta_pay_eligible }.from(false).to(true)
      end

      it 'updates the accounts zeta pay eligibility if value is false' do
        account.update(zeta_pay_eligible: true)
        expect {
          subject.resolve(id: account.id, zeta_pay_eligible: false)
        }.to change { account.reload.zeta_pay_eligible }.from(true).to(false)
      end

      it 'doesnt update the accounts zeta pay eligibility if nil is passed' do
        expect { subject.resolve(id: account.id) }.to_not change {
                        account.reload.zeta_pay_eligible
                      }
      end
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
          meta: {
            id: account.id,
            async: true,
            responsible_id: user.id
          }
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
    let(:mutation_string) { <<-GRAPHQL }
      mutation editAccount($input: EditAccountInput!) {
        editAccount(input: $input) {
          account {
            id
            zetaPayEligible
            billReserveWindowDays
            billReserveWindowEnd
          }
        }
      }
      GRAPHQL

    let(:response) do
      mutation(
        mutation_string,
        variables: {
          input: {
            id: account.id
          }
        },
        context: ctx
      )
    end

    it 'should return the expected response' do
      allow_any_instance_of(Account).to receive(
        :updated_balance_data
      ).and_return OpenStruct.new(current_balance: 0, available_balance: 0)
      acct = response.data.dig('editAccount', 'account')
      expect(acct).to match(
        'id' => account.id.to_s,
        'zetaPayEligible' => false,
        'billReserveWindowDays' => account.bill_reserve_window_days,
        'billReserveWindowEnd' =>
          account.bill_reserve_window_end.to_date.iso8601
      )
    end
  end
end

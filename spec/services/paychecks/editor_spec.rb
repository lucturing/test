require 'rails_helper'

RSpec.describe Paychecks::Editor do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:paycheck) { create(:paycheck, account: account) }

  subject { described_class.new(data: data, paycheck: paycheck) }

  describe 'process' do
    let(:data) do
      {
        name: 'Edited Paycheck',
        amount_in_cents: 1000_00,
        frequency: 'monthly',
        starts_on: 1.week.from_now.to_date,
        owner_id: user.id,
        day_one: 4,
        day_two: nil
      }
    end

    context 'for valid params' do
      it 'edits a paycheck' do
        expect(paycheck.name).to_not eq data[:name]
        expect(paycheck.amount_in_cents).to_not eq data[:amount_in_cents]
        expect(paycheck.frequency).to_not eq data[:frequency]
        expect(paycheck.starts_on).to_not eq data[:starts_on]
        expect(paycheck.owner_id).to_not eq data[:owner_id]
        expect(paycheck.day_one).to_not eq data[:day_one]
        expect(paycheck.day_two).to_not eq data[:day_two]
        subject.process
        expect(subject.errors).to eq []
        expect(paycheck.reload.name).to eq data[:name]
        expect(paycheck.amount_in_cents).to eq data[:amount_in_cents]
        expect(paycheck.frequency).to eq data[:frequency]
        expect(paycheck.starts_on).to eq data[:starts_on]
        expect(paycheck.owner_id).to eq data[:owner_id]
        expect(paycheck.day_one).to eq data[:day_one]
        expect(paycheck.day_two).to eq data[:day_two]
      end
    end

    context 'for an account with other paycheck rules that would break the limit' do
      let!(:p2) do
        create(
          :paycheck,
          :with_rules,
          account: account,
          frequency: 'monthly',
          day_one: 4,
          disbursements: [
            { to_id: cp.id, to_type: 'Counterparty', amount_in_cents: 100 }
          ]
        )
      end
      let(:cp) { create(:counterparty, :ach, creator: user) }
      let!(:paycheck_rule) do
        create(
          :paycheck_rule,
          paycheck: paycheck,
          disbursements: [
            { to_id: cp.id, to_type: 'Counterparty', amount_in_cents: 9999_99 }
          ]
        )
      end

      let(:data) { { frequency: 'monthly', day_one: 4 } }

      it 'doesnt change the paycheck and returns an error' do
        subject.process
        expect(paycheck.reload.frequency).to_not eq 'monthly'
        expect(subject.errors).to eq [
             {
               field: 'amount_in_cents',
               error:
                 "Sorry, this is over your paycheck automation transfer limit for #{p2.next_predicted_date.strftime('%m/%d/%Y')}."
             }
           ]
      end
    end
  end
end

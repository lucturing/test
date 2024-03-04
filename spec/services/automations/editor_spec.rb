require 'rails_helper'

RSpec.describe Automations::Editor do
  let(:account) { create(:account, :with_limits) }
  let(:user) { account.users.first }
  let(:automation) { create(:automation, account: account) }
  let(:counterparty) { create(:counterparty, :ach, creator: user) }

  subject { described_class.new(data: data, automation: automation) }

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
        expect(automation.name).to_not eq data[:name]
        expect(automation.amount_in_cents).to_not eq data[:amount_in_cents]
        expect(automation.frequency).to_not eq data[:frequency]
        expect(automation.starts_on).to_not eq data[:starts_on]
        expect(automation.owner_id).to_not eq data[:owner_id]
        expect(automation.day_one).to_not eq data[:day_one]
        expect(automation.day_two).to_not eq data[:day_two]
        subject.process
        expect(subject.errors).to eq []
        expect(automation.reload.name).to eq data[:name]
        expect(automation.amount_in_cents).to eq data[:amount_in_cents]
        expect(automation.frequency).to eq data[:frequency]
        expect(automation.starts_on).to eq data[:starts_on]
        expect(automation.owner_id).to eq data[:owner_id]
        expect(automation.day_one).to eq data[:day_one]
        expect(automation.day_two).to eq data[:day_two]
      end
    end

    context 'when the automation is built off a recurring transfer' do
      let(:recurring_transfer) do
        create(
          :recurring_transfer,
          account: account,
          creator: user,
          to: account,
          from: counterparty,
          frequency: 'monthly',
          day_one: 1,
          creator: user
        )
      end
      let(:automation) do
        create(
          :automation,
          account: account,
          frequency: 'monthly',
          day_one: 1,
          source: recurring_transfer
        )
      end

      context 'when the schedule is changed' do
        it 'updates the recurring transfer accordingly', :aggregate_failures do
          expect { subject.process }.to change {
            automation.reload.source.day_one
          }.to(4)
          expect(subject.errors).to eq []
        end
      end
    end

    context 'for an account with other automation rules that would break the limit' do
      let(:account) { create(:account) }

      let!(:p2) do
        create(
          :automation,
          :with_rules,
          account: account,
          frequency: 'monthly',
          day_one: 4,
          disbursements: [{ target: cp, amount_in_cents: 100 }]
        )
      end
      let(:cp) { create(:counterparty, :ach, creator: user) }
      let!(:automation_rule) do
        create(:automation_rule, automation: automation).tap do |pr|
          pr.automation_disbursements.create(
            target: cp,
            amount_in_cents: 9999_99
          )
        end
      end

      let(:data) { { frequency: 'monthly', day_one: 4 } }

      it 'doesnt change the paycheck and returns an error',
         :aggregate_failures do
        subject.process
        expect(automation.reload.frequency).to_not eq 'monthly'
        expect(subject.errors).to eq [
             {
               field: 'amount_in_cents',
               error:
                 "Sorry, this is over your automation transfer limit for #{p2.next_predicted_date.strftime('%m/%d/%Y')}."
             }
           ]
      end
    end
  end
end

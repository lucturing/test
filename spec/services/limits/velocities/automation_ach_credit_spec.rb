require 'rails_helper'

RSpec.describe Limits::Velocities::AutomationAchCredit do
  let(:account) do
    create :account,
           last_available_balance: 1000,
           last_balance_updates_at: Time.current
  end

  describe '#validate_amount' do
    subject do
      described_class
        .new(account: account)
        .validate_amount(amount_in_cents: amt, process_on: process_on)
    end

    context 'account does not have a limit for check issuing' do
      let(:amt) { 200 }
      let(:process_on) { Date.current }

      it 'includes error' do
        expect(subject).to contain_exactly(
          {
            account:
              'Account has no limit restriction for day period for automation_ach_credit'
          },
          {
            account:
              'Account has no limit restriction for week period for automation_ach_credit'
          },
          {
            account:
              'Account has no limit restriction for month period for automation_ach_credit'
          }
        )
      end
    end
    context 'limits exist' do
      let!(:day_limit) do
        create :limit_restriction,
               amount_in_cents: 201,
               limited_object: account,
               limit_type: LimitRestriction::AUTOMATION_ACH_CREDIT_KEY
      end
      let!(:week_limit) do
        create :limit_restriction,
               limited_object: account,
               period: 'week',
               limit_type: LimitRestriction::AUTOMATION_ACH_CREDIT_KEY
      end
      let!(:month_limit) do
        create :limit_restriction,
               period: 'month',
               limited_object: account,
               limit_type: LimitRestriction::AUTOMATION_ACH_CREDIT_KEY
      end
      let(:amt) { 200 }
      let(:process_on) { Date.current }

      context 'limit will not be exceeded' do
        it 'is empty' do
          expect(subject).to be_empty
        end
      end

      context 'amount is higher than limit' do
        let(:amt) { 202 }

        it 'returns errors' do
          expect(subject).to contain_exactly(
            { day: 'Exceeds the current limit' }
          )
        end
      end

      context 'amount + existing utilization amount is higher than limit' do
        let(:user) { account.users.first }
        let(:personal_account) { create :account, owners: [user] }
        let(:paycheck) { create(:paycheck, account: account) }
        let(:cp) { create(:counterparty, :ach, creator: user) }
        let(:goal) { create(:goal, account: account) }
        let(:disbursements) do
          [
            { to_id: cp.id, to_type: 'Counterparty', amount_in_cents: 100_00 },
            { to_id: goal.id, to_type: 'Goal', amount_in_cents: 12_00 }
          ]
        end
        let!(:paycheck_rule) do
          create(
            :paycheck_rule,
            paycheck: paycheck,
            disbursements: disbursements
          ).tap { |pr| pr.payday_instances.update_all(process_on: Date.today) }
        end

        let(:amt) { 100 }

        it 'returns errors' do
          expect(subject).to contain_exactly(
            { day: 'Exceeds the current limit' }
          )
        end
      end
    end
  end
end

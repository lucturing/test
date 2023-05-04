require 'rails_helper'

RSpec.describe Limits::Velocities::CheckIssue do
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
              'Account has no limit restriction for day period for check_issue'
          },
          {
            account:
              'Account has no limit restriction for week period for check_issue'
          },
          {
            account:
              'Account has no limit restriction for month period for check_issue'
          }
        )
      end
    end
    context 'limits exist' do
      let!(:day_limit) do
        create :limit_restriction,
               amount_in_cents: 201,
               limited_object: account,
               limit_type: LimitRestriction::CHECK_ISSUE_KEY
      end
      let!(:week_limit) do
        create :limit_restriction,
               limited_object: account,
               period: 'week',
               limit_type: LimitRestriction::CHECK_ISSUE_KEY
      end
      let!(:month_limit) do
        create :limit_restriction,
               period: 'month',
               limited_object: account,
               limit_type: LimitRestriction::CHECK_ISSUE_KEY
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
        let(:counterparty) do
          create :counterparty, :check, creator: account.users.first
        end
        let!(:check_xfer) do
          create :transfer,
                 account: account,
                 to: counterparty,
                 from: account,
                 amount_in_cents: 102,
                 process_on: Date.current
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

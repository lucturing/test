require 'rails_helper'

RSpec.describe Limits::Velocities::ZetaPay do
  let!(:account) do
    create(
      :account,
      last_available_balance: 1000,
      last_balance_updates_at: Time.current
    ).tap do |a|
      # The accounts factory pre-creates a limit restriction
      # for zeta_pay, so we're killing it with fire here
      a.limit_restrictions.destroy_all
    end
  end

  describe '#validate_amount' do
    subject do
      described_class
        .new(account: account)
        .validate_amount(amount_in_cents: amt, process_on: process_on)
    end

    context 'account does not have a limit for zeta_pay' do
      let(:amt) { 200 }
      let(:process_on) { Date.current }

      it 'includes error' do
        expect(subject).to contain_exactly(
          {
            account:
              'Account has no limit restriction for day period for zeta_pay'
          },
          {
            account:
              'Account has no limit restriction for week period for zeta_pay'
          },
          {
            account:
              'Account has no limit restriction for month period for zeta_pay'
          }
        )
      end
    end

    context 'limits exist' do
      before { account.limit_restrictions.destroy_all }

      let!(:day_limit) do
        create :limit_restriction,
               amount_in_cents: 201,
               limited_object: account,
               limit_type: LimitRestriction::ZETA_PAY_KEY
      end
      let!(:week_limit) do
        create :limit_restriction,
               limited_object: account,
               period: 'week',
               limit_type: LimitRestriction::ZETA_PAY_KEY
      end
      let!(:month_limit) do
        create :limit_restriction,
               period: 'month',
               limited_object: account,
               limit_type: LimitRestriction::ZETA_PAY_KEY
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
        let!(:transfer) do
          create(
            :transfer,
            creator: user,
            from: account,
            to: indie_account,
            amount_in_cents: 102,
            context: 'paysomeone',
            limit_type: Transfer::ZETA_PAY_KEY,
            process_on: Date.current
          )
        end
        let!(:indie_account) do
          create(
            :account,
            :individual,
            :zeta_pay_eligible,
            owners: [user.partners.first]
          )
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

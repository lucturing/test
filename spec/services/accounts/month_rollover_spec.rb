require 'rails_helper'

RSpec.describe Accounts::MonthRollover do
  let!(:account) { create(:account) }

  let(:subject) { described_class.new(account: account) }

  describe '#initialize_new_account' do
    it 'creates the first monthly snapshot with expected args' do
      expect { subject.initialize_new_account }.to change(
        account.monthly_account_snapshots,
        :count
      ).by(1)
      mas = account.monthly_account_snapshots.last
      expect(mas.month).to eq Time.current.month
      expect(mas.year).to eq Time.current.year
      expect(mas.starting_available_balance_in_cents).to eq 0
      expect(mas.starting_current_balance_in_cents).to eq 0
      expect(mas.starting_recorded_at).to_not eq nil
    end
  end

  describe '#record_account_closure' do
    let(:mas) { subject.initialize_new_account }
    it 'records closing balances for starting and ending as needed' do
      expect(mas).to have_attributes(
        starting_available_balance_in_cents: 0,
        starting_current_balance_in_cents: 0,
        ending_available_balance_in_cents: nil,
        ending_current_balance_in_cents: nil
      )
      expect(subject.snapshotter).to receive(:balances)
        .at_least(1)
        .times.and_return OpenStruct.new(
                    total_balance: 100,
                    total_current_balance: 10
                  )
      subject.record_account_closure
      expect(mas.reload).to have_attributes(
        starting_available_balance_in_cents: 0,
        starting_current_balance_in_cents: 0,
        ending_available_balance_in_cents: 100,
        ending_current_balance_in_cents: 10
      )
    end
  end

  describe '#previous_snapshot' do
    it 'creates a new snapshot if one doesnt exist' do
      expect { subject.previous_snapshot }.to change(
        account.monthly_account_snapshots,
        :count
      ).by(1)
      expect(subject.previous_snapshot).to have_attributes(
        account: account,
        month: 1.month.ago.month,
        year: 1.month.ago.year
      )
    end

    it 'returns the existing snapshot if it exists' do
      mas = subject.initialize_new_account
      mas.update(month: 1.month.ago.month, year: 1.month.ago.year)
      expect(subject.previous_snapshot).to eq mas
    end
  end

  describe '#current_snapshot' do
    it 'creates a new snapshot if one doesnt exist' do
      expect { subject.current_snapshot }.to change(
        account.monthly_account_snapshots,
        :count
      ).by(1)
      expect(subject.current_snapshot).to have_attributes(
        account: account,
        month: Date.today.month,
        year: Date.today.year
      )
    end

    it 'returns the existing snapshot if it exists' do
      mas = subject.initialize_new_account
      expect(subject.current_snapshot).to eq mas
    end
  end

  describe '#process' do
    before do
      expect(subject.snapshotter).to receive(:capture).and_return true
      expect(subject.snapshotter).to receive(:balances)
        .at_least(1)
        .times.and_return OpenStruct.new(
                    total_balance: 100,
                    total_current_balance: 50
                  )
    end
    it 'triggers a DD Tier check' do
      expect(subject).to receive(:handle_dd_tier)
      subject.process
    end

    context 'avg daily balance capture' do
      it 'captures the avg daily balance for last month' do
        d = 1.month.ago.beginning_of_month
        while d < Time.current.beginning_of_month
          account.balance_snapshots.create(
            recorded_at: d,
            eod_source_balance_in_cents: rand(0..1000_00)
          )
          d += 1.day
        end
        expect { subject.process }.to change(
            subject.previous_snapshot,
            :avg_daily_balance_in_cents
          )
          .from(nil)
          .to(
            BalanceSnapshot
              .where(obj: account, recorded_at: 1.month.ago.all_month)
              .average(:eod_source_balance_in_cents)
              .to_i
          )
      end

      it 'properly averages the whole month even if theres incomplete numbers of snaps' do
        d = 1.month.ago.end_of_month - 3.days
        while d < Time.current.beginning_of_month
          account.balance_snapshots.create(
            recorded_at: d,
            eod_source_balance_in_cents: 100_00
          )
          d += 1.day
        end
        expect { subject.process }.to change(
            subject.previous_snapshot,
            :avg_daily_balance_in_cents
          )
          .from(nil)
          .to(400_00 / 1.month.ago.end_of_month.day)
      end
    end
  end

  describe '#handle_dd_tier' do
    let(:mas) { subject.initialize_new_account }
    let(:last_mas) do
      account.monthly_account_snapshots.create(
        month: 1.month.ago.month,
        year: 1.month.ago.year
      )
    end

    it 'does nothing if the current snapshot is vip' do
      mas.update(is_vip: true)
      expect { subject.handle_dd_tier }.to_not change(mas, :dd_payroll)
    end

    context 'when current month isnt on DD tier' do
      context 'and last month was on dd tier' do
        before { last_mas.update(is_vip: true) }

        it 'calls the manager to disable access' do
          mgr = Tiers::Vip.new(account: account)
          expect(mgr).to receive(:disable).and_call_original
          expect(Tiers::Vip).to receive(:new).with(
            account: account,
            affected_month: Time.current.month,
            affected_year: Time.current.year
          ).and_return mgr
          subject.handle_dd_tier
        end
      end

      context 'and last month had a good avg balance' do
        before do
          subject.previous_snapshot.update(avg_daily_balance_in_cents: 5200_00)
        end

        it 'enables the current month' do
          mgr = Tiers::Vip.new(account: account)
          expect(mgr).to receive(:enable_if_qualifies).and_call_original
          expect(Tiers::Vip).to receive(:new).with(
            account: account,
            affected_month: Time.current.month,
            affected_year: Time.current.year
          ).and_return mgr
          subject.handle_dd_tier
          expect(mas.reload.is_vip?).to eq true
        end
      end
    end
  end
end

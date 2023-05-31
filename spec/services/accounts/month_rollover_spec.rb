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
      expect(account).to receive(:updated_balance_data).and_return OpenStruct
                                                  .new(
                                                  available_balance: 100,
                                                  current_balance: 10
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
      allow(subject).to receive(:balance_data).and_return OpenStruct.new(
                                          available_balance: 100,
                                          current_balance: 50
                                        )
    end
    it 'triggers a DD Tier check' do
      expect(subject).to receive(:handle_dd_tier)
      subject.process
    end
  end

  describe '#handle_dd_tier' do
    let(:mas) { subject.initialize_new_account }

    it 'does nothing if the current snapshot is dd payroll' do
      mas.update(dd_payroll: true)
      expect(Tiers::Manager).to_not receive(:new)
      subject.handle_dd_tier
    end

    context 'when current month isnt on DD tier' do
      let(:last_mas) do
        account.monthly_account_snapshots.create(
          month: 1.month.ago.month,
          year: 1.month.ago.year
        )
      end

      context 'and last month was on dd tier' do
        before { last_mas.update(dd_payroll: true) }

        it 'calls the manager to disable access' do
          mgr = Tiers::Manager.new(tier: 'direct_deposit', obj: account)
          disabler = mgr.disabler
          expect(disabler).to receive(:process).and_call_original
          expect(mgr).to receive(:disabler).and_return disabler
          expect(Tiers::Manager).to receive(:new).with(
            tier: 'direct_deposit',
            obj: account
          ).and_return mgr
          subject.handle_dd_tier
        end
      end
    end
  end
end

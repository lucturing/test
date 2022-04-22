require 'rails_helper'

RSpec.describe Canary::Domains::Bills do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:ea) { create(:external_account, creator: user) }
  let(:bill) { create(:bill, source: ea, creator: user) }

  let(:subject) do
    described_class.new('bills.find_out_of_plaid_sync', { id: bill.id })
  end

  describe '#new' do
    it 'finds the bill if provided' do
      expect(
        described_class.new('bills.find_out_of_plaid_sync', { async: true }).obj
      ).to eq nil
      expect(subject.obj).to eq bill
    end
  end

  describe '#find_out_of_plaid_sync' do
    it 'gets called via the feeder' do
      expect(Canary::Monitors::Bills::PlaidSyncChecker).to receive(:analyze_all)
      Canary::Feeder.trigger('bills.find_out_of_plaid_sync')
    end

    it 'enqueues the job to get them all checked if no id is provided' do
      expect(Canary::Monitors::Bills::PlaidSyncChecker).to receive(:analyze_all)
      described_class.new('bills.find_out_of_plaid_sync').process
    end

    it 'analyzes a single bill when provided' do
      expect(Canary::Monitors::Bills::PlaidSyncChecker).to_not(
        receive(:analyze_all)
      )
      psc = Canary::Monitors::Bills::PlaidSyncChecker.new(bill: bill)
      expect(psc).to receive(:process)
      expect(Canary::Monitors::Bills::PlaidSyncChecker).to receive(:new).with(
        bill: bill
      ).and_return psc
      described_class.new('bills.find_out_of_plaid_sync', { id: bill.id })
        .process
    end
  end

  describe '#ensure_upcoming_payments' do
    it 'gets called via the feeder' do
      expect_any_instance_of(Canary::Domains::Bills).to receive(
        :ensure_upcoming_payments
      )
      Canary::Feeder.trigger('bills.ensure_upcoming_payments')
    end

    it 'makes sure upcoming payments are created' do
      bill = create(:bill, creator: user)
      bill.reload.bill_payments.last.update(due_date: Date.today)
      expect_any_instance_of(Bill).to receive(:create_upcoming_payments)
      described_class.new('bills.ensure_upcoming_payments').process
    end
  end
end

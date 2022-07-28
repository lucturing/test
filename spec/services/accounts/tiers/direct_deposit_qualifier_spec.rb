require 'rails_helper'

RSpec.describe Accounts::Tiers::DirectDepositQualifier do
  let!(:account) { create(:account) }
  let!(:tx) do
    create(
      :posted_tran,
      account: account,
      direct_deposit: true,
      amount_in_cents: 1_000_000,
      occurred_at: 1.days.ago
    )
  end

  let(:subject) { described_class.new(tx: tx) }
  let(:process) { subject.process }

  let(:month) { (tx.occurred_at + 1.month).month }

  let(:year) { (tx.occurred_at + 1.month).year }

  let!(:snapshot) do
    create(
      :monthly_account_snapshot,
      account: account,
      month: month,
      year: year,
      dd_payroll: nil
    )
  end

  let(:job) do
    Accounts::Tiers::DirectDepositQualifierJob.set(
      wait_until: 1.minutes.from_now
    )
  end

  let(:mutex) { RedisMutex.new("#{described_class.name}.#{account.id}") }

  describe '#process' do
    it 'successfully modifies or creates a new monthly account snapshot' do
      expect(snapshot.dd_payroll).to eq nil
      subject.process
      expect(snapshot.reload.dd_payroll).to eq true
    end

    it 'returns false if direct_deposit is not set on the tx' do
      tx.update(direct_deposit: false)
      expect_any_instance_of(MonthlyAccountSnapshot).to_not receive(:update)
    end

    it 'exits safely if the account does not qualify for dd tier' do
      tx.update(amount_in_cents: 300_00)
      expect_any_instance_of(MonthlyAccountSnapshot).to_not receive(:update)
      process
    end

    it 'enqueues a retry job if record not unique error is raised' do
      expect_any_instance_of(MonthlyAccountSnapshot).to receive(:update)
        .and_raise(ActiveRecord::RecordNotUnique)
      expect(Accounts::Tiers::DirectDepositQualifierJob).to receive(
        :set
      ).and_return job
      expect(job).to receive(:perform_later)
        .with(tx_id: tx.id)
        .and_call_original
      expect { subject.process }.to_not change(snapshot, :dd_payroll)
    end
  end

  it 'enqueues a retry job if there is already a lock on modifying the account' do
    mutex.lock
    expect(Accounts::Tiers::DirectDepositQualifierJob).to receive(
      :set
    ).and_return job
    expect(job).to receive(:perform_later).with(tx_id: tx.id).and_call_original
    expect { subject.process }.to_not change(snapshot, :dd_payroll)
    mutex.unlock
  end
end

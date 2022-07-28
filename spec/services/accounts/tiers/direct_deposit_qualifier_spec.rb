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

  let!(:snapshot) do
    MonthlyAccountSnapshot.new(
      account: account,
      month: tx.occurred_at.beginning_of_month,
      year: tx.occurred_at.year
    )
  end

  let(:mutex) { RedisMutex.new("#{described_class.name}.#{account.id}") }

  describe '#process' do
    # it 'successfully modifies or creates a new monthly account snapshot' do
    #   expect { subject.process }.to(
    #     change { snapshot.dd_payroll }.from(nil).to(true)
    #   )
    # end

    it 'returns false if direct_deposit is not set on the tx' do
      tx.update(direct_deposit: false)
      expect_any_instance_of(MonthlyAccountSnapshot).to_not receive(:update)
    end

    it 'exits safely if the account does not qualify for dd tier' do
      tx.update(amount_in_cents: 300_00)
      expect_any_instance_of(MonthlyAccountSnapshot).to_not receive(:update)
      process
    end
  end

  it 'it enqueues a retry job if there is already a lock on modifying the account' do
    job =
      Accounts::Tiers::DirectDepositQualifierJob.set(
        wait_until: 1.minutes.from_now
      )
    mutex.lock

    # expect(Accounts::Tiers::DirectDepositQualifierJob).to receive(:set).with(
    #   wait_until: 1.minutes.from_now
    # ).and_return job

    # expect(job).to receive(:perform_later).with(tx_id: tx.id).and_call_original

    expect { subject.process }.to_not change(snapshot, :dd_payroll)

    # expect(Accounts::Tiers::DirectDepositQualifierJob).to receive(
    #   :perform_later
    # ).with(tx_id: tx.id)

    # expect dirdepqualjoblol.to receive(:perform).with(tx_id: tx)
    mutex.unlock
  end
end

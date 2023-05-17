require 'rails_helper'

RSpec.describe BatchTrackers::Processors::UnlimitedTransfers do
  let!(:account) { create(:account) }
  let(:goal) { create(:goal, account: account, creator: account.users.first) }
  let(:cp) { create(:counterparty, :ach, creator: account.users.first) }
  let(:batch) do
    create(
      :batch_tracker,
      account: account,
      batch_type: 'standard_transfers',
      schedule_date: Date.current
    )
  end
  let!(:xfer) do
    create(
      :transfer,
      from: cp,
      to: goal,
      creator: goal.creator,
      amount_in_cents: 10,
      process_on: Date.current,
      batch_tracker: batch,
      limit_type: 'ach_debit'
    )
  end

  let(:subject) { described_class.new(batch: batch, limit_type: 'ach_debit') }

  describe '#new' do
    it 'requires a batch and a limit type' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#to_process' do
    it 'returns the transfers in this batch for this limit type' do
      expect(subject.to_process.to_a).to eq [xfer]
    end

    it 'doesnt return transfers for a wrong limit type' do
      expect(
        described_class
          .new(batch: batch, limit_type: 'zeta_book')
          .to_process
          .to_a
      ).to eq []
    end
  end

  describe '#process' do
    it 'enqueues the submission of the transfers' do
      expect(Transfers::SubmittalJob).to receive(:perform_later).with(
        transfer_id: xfer.id
      )
      subject.process
    end

    it 'records a system log' do
      expect { subject.process }.to change(SystemLog, :count).by(1)
      log = SystemLog.last
      expect(log).to have_attributes(
        context: 'info',
        event: 'standard_transfers_ach_debit_processed',
        message: 'Batch successfully processed',
        data: {
          'date' => Date.current.to_s,
          'batch_id' => batch.id
        },
        source: account
      )
    end
  end
end

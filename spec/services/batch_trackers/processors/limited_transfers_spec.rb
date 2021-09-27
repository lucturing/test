require 'rails_helper'

RSpec.describe BatchTrackers::Processors::LimitedTransfers do
  let!(:account) { create(:account) }
  let(:cp) { create(:counterparty, creator: account.users.first) }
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
      to: account,
      creator: account.users.first,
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
          .new(batch: batch, limit_type: 'ach_credit')
          .to_process
          .to_a
      ).to eq []
    end
  end

  describe '#process' do
    it 'enqueues the submission of the transfers if there are no limit violations' do
      expect(subject).to receive(:limit_violations).and_return([])
      expect(subject).to receive(:send_batch)
      subject.process
    end

    it 'handles the violations if there are limit violations' do
      expect(subject).to receive(:limit_violations).and_return(['day'])
      expect(subject).to receive(:handle_limit_violation)
      subject.process
    end

    describe '#send_batch' do
      it 'enqueues the submission of the transfers' do
        expect(Transfers::SubmittalJob).to receive(:perform_later).with(
          transfer_id: xfer.id
        )
        subject.send_batch
      end

      it 'records a system log' do
        expect { subject.send_batch }.to change(SystemLog, :count).by(1)
        log = SystemLog.last
        expect(log).to have_attributes(
          context: 'info',
          event: 'standard_transfers_ach_debit_processed',
          message: 'Batch successfully processed',
          data: {
            'date' => Date.current.to_s,
            'batch_id' => batch.id
          },
          object: account
        )
      end
    end

    describe '#handle_limit_violation' do
      pending
    end

    describe '#limit_violations' do
      pending
    end

    describe '#velocity_for' do
      pending
    end

    describe '#limit_for' do
      pending
    end
  end
end

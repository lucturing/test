require 'rails_helper'

RSpec.describe BatchTrackers::Processor do
  let!(:account) { create(:account) }
  let(:cp) { create(:counterparty, creator: account.users.first) }
  let(:goal) { create(:goal, account: account, creator: account.users.first) }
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
      amount_in_cents: 10_000,
      process_on: Date.current,
      batch_tracker: batch,
      limit_type: 'ach_debit'
    )
  end
  let!(:xfer2) do
    create(
      :transfer,
      from: account,
      to: goal,
      creator: account.users.first,
      amount_in_cents: 5000,
      process_on: Date.current,
      batch_tracker: batch,
      limit_type: 'zeta_book'
    )
  end

  let(:subject) { described_class.new(batch: batch) }

  describe '#batch_limit_types' do
    it 'returns all the limit types in the batch' do
      expect(subject.batch_limit_types).to match_array %w[zeta_book ach_debit]
    end
  end

  describe '#process' do
    context 'for standard batch' do
      it 'calls to run the standard batch' do
        batch.update(batch_type: 'standard_transfers')
        expect(subject).to receive(:process_standard_transfers)
        subject.process
      end
    end

    context 'for sameday batch' do
      it 'calls to run the sameday batch' do
        batch.update(batch_type: 'sameday_transfers')
        expect(subject).to receive(:process_sameday_transfers)
        subject.process
      end
    end

    context 'unknown processor' do
      it 'raises an error' do
        batch.update(batch_type: 'who_knows')
        expect { subject.process }.to raise_error BatchTrackers::ProcessorError
      end
    end
  end

  describe '#process_standard_transfers' do
    it 'runs the batch' do
      expect(subject).to receive(:run_transfer_batch)
      subject.process
    end
  end

  describe '#process_sameday_transfers' do
    before { batch.update(batch_type: 'sameday_transfers') }

    it 'runs the batch' do
      expect(subject).to receive(:run_transfer_batch)
      subject.process
    end
  end

  describe '#run_transfer_batch' do
    it 'runs the correct processor for limited types' do
      expect(subject).to receive(:batch_limit_types).and_return ['ach_debit']
      blt =
        BatchTrackers::Processors::LimitedTransfers.new(
          batch: batch,
          limit_type: 'ach_debit'
        )
      expect(blt).to receive(:process)
      expect(BatchTrackers::Processors::LimitedTransfers).to receive(:new).with(
        batch: batch,
        limit_type: 'ach_debit'
      ).and_return blt
      subject.run_transfer_batch
    end

    it 'runs the correct processor for unlimited types' do
      expect(subject).to receive(:batch_limit_types).and_return ['zeta_book']
      blt =
        BatchTrackers::Processors::UnlimitedTransfers.new(
          batch: batch,
          limit_type: 'zeta_book'
        )
      expect(blt).to receive(:process)
      expect(BatchTrackers::Processors::UnlimitedTransfers).to receive(:new)
        .with(batch: batch, limit_type: 'zeta_book').and_return blt
      subject.run_transfer_batch
    end

    it 'udpates the batch to mark completed', :include_vault_client do
      expect(batch.completed_at).to eq nil
      expect { subject.process }.to change(batch, :completed_at).from(nil)
      expect(batch.reload.completed_at).to_not eq nil
    end
  end
end

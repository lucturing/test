require 'rails_helper'

RSpec.describe Transfers::BatchProcessor do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:goal) { create(:goal, creator: user, account: account) }
  let(:cp) { create(:counterparty, account: account, creator: user) }

  describe '.enqueue_status_checks' do
    let(:external_xfer) do
      create(
        :transfer,
        from: cp,
        to: account,
        creator: user,
        amount_in_cents: 10_000,
        status: 'processing',
        processed_at: 1.day.ago,
        tp_id: 'abc123'
      )
    end
    it 'doesnt enqueue a job for an unprocessed book transfer' do
      xfer =
        create(
          :transfer,
          from: account,
          to: goal,
          creator: user,
          amount_in_cents: 10_000
        )
      expect(xfer.persisted?).to eq true
      expect(xfer.processed_at).to eq nil
      expect(Transfers::StatusUpdaterJob).to_not receive(:perform_later)
      described_class.enqueue_status_checks
    end

    it 'doesnt enqueue a job for an processed book transfer' do
      xfer =
        create(
          :transfer,
          from: account,
          to: goal,
          creator: user,
          amount_in_cents: 10_000,
          processed_at: 1.day.ago,
          status: 'sent'
        )
      expect(xfer.persisted?).to eq true
      expect(Transfers::StatusUpdaterJob).to_not receive(:perform_later)
      described_class.enqueue_status_checks
    end

    it 'doesnt enqueue a job for an unprocessed external transfer' do
      external_xfer.update(processed_at: nil, status: 'hold')
      expect(external_xfer.persisted?).to eq true
      expect(Transfers::StatusUpdaterJob).to_not receive(:perform_later)
      described_class.enqueue_status_checks
    end

    it 'enqueues a job for a processing external transfer' do
      external_xfer.update(status: 'processing')
      expect(external_xfer.persisted?).to eq true
      expect(Transfers::StatusUpdaterJob).to receive(:perform_later).with(
        transfer_id: external_xfer.id
      )
      described_class.enqueue_status_checks
    end

    it 'doesnt enqueue a job for an sent external transfer from 11 days ago' do
      external_xfer.update(processed_at: 11.days.ago)
      expect(external_xfer.persisted?).to eq true
      expect(Transfers::StatusUpdaterJob).to receive(:perform_later)
      described_class.enqueue_status_checks
    end

    it 'enqueues a job for an sent external transfer from 9 days ago' do
      external_xfer.update(status: 'sent', processed_at: 9.days.ago)
      expect(external_xfer.persisted?).to eq true
      expect(Transfers::StatusUpdaterJob).to receive(:perform_later).with(
        transfer_id: external_xfer.id
      )
      described_class.enqueue_status_checks
    end

    it 'doesnt enqueue a job for an canceled external transfer from 10 days ago' do
      external_xfer.update(status: 'canceled')
      expect(external_xfer.persisted?).to eq true
      expect(Transfers::StatusUpdaterJob).to_not receive(:perform_later)
      described_class.enqueue_status_checks
    end

    it 'doesnt enqueue a job for a returned external transfer from 10 days ago' do
      external_xfer.update(status: 'returned')
      expect(external_xfer.persisted?).to eq true
      expect(Transfers::StatusUpdaterJob).to_not receive(:perform_later)
      described_class.enqueue_status_checks
    end
  end
end

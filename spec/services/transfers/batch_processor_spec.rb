require 'rails_helper'

RSpec.describe Transfers::BatchProcessor do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:goal) { create(:goal, creator: user, account: account) }
  let(:cp) { create(:counterparty, account: account, creator: user) }

  describe '.enqueue_sameday_batch' do
    let(:wire_cp) do
      create(:counterparty, :wire, account: account, creator: user)
    end

    let!(:already_processed) do
      create(
        :transfer,
        from: cp,
        to: account,
        creator: user,
        amount_in_cents: 10_000,
        service: 'sameday',
        status: 'processing',
        process_on: 1.day.ago,
        processed_at: 1.day.ago
      )
    end

    let!(:unprocessed_ach) do
      create(
        :transfer,
        from: cp,
        to: account,
        creator: user,
        amount_in_cents: 10_000,
        service: 'sameday',
        status: 'hold',
        process_on: Date.current,
        processed_at: nil
      )
    end

    let!(:unprocessed_wire) do
      create(
        :transfer,
        from: account,
        to: wire_cp,
        creator: user,
        amount_in_cents: 10_000,
        service: 'sameday',
        status: 'hold',
        process_on: Date.current,
        processed_at: nil
      )
    end

    let!(:canceled_unprocessed_ach) do
      create(
        :transfer,
        from: cp,
        to: account,
        creator: user,
        amount_in_cents: 10_000,
        service: 'sameday',
        status: 'canceled',
        process_on: Date.current,
        processed_at: nil,
        canceled_at: 1.day.ago
      )
    end

    let!(:canceled_unprocessed_wire) do
      create(
        :transfer,
        from: account,
        to: wire_cp,
        creator: user,
        amount_in_cents: 10_000,
        service: 'sameday',
        status: 'canceled',
        process_on: Date.current,
        processed_at: nil,
        canceled_at: 1.day.ago
      )
    end

    it 'includes unprocessed uncanceled sameday or wire xfers where process_on is today or earlier' do
      [unprocessed_ach, unprocessed_wire].each do |xfer|
        expect(Transfers::SubmittalJob).to receive(:perform_later).with(
          transfer_id: xfer.id
        )
      end
      described_class.enqueue_sameday_batch
    end
  end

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
      expect(Transfers::UpdaterJob).to_not receive(:perform_later)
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
      expect(Transfers::UpdaterJob).to_not receive(:perform_later)
      described_class.enqueue_status_checks
    end

    it 'doesnt enqueue a job for an unprocessed external transfer' do
      external_xfer.update(processed_at: nil, status: 'hold')
      expect(external_xfer.persisted?).to eq true
      expect(Transfers::UpdaterJob).to_not receive(:perform_later)
      described_class.enqueue_status_checks
    end

    it 'enqueues a job for a processing external transfer' do
      external_xfer.update(status: 'processing')
      expect(external_xfer.persisted?).to eq true
      expect(Transfers::UpdaterJob).to receive(:perform_later).with(
        transfer_id: external_xfer.id
      )
      described_class.enqueue_status_checks
    end

    it 'doesnt enqueue a job for an sent external transfer from 11 days ago' do
      external_xfer.update(processed_at: 11.days.ago)
      expect(external_xfer.persisted?).to eq true
      expect(Transfers::UpdaterJob).to receive(:perform_later)
      described_class.enqueue_status_checks
    end

    it 'enqueues a job for an sent external transfer from 9 days ago' do
      external_xfer.update(status: 'sent', processed_at: 9.days.ago)
      expect(external_xfer.persisted?).to eq true
      expect(Transfers::UpdaterJob).to receive(:perform_later).with(
        transfer_id: external_xfer.id
      )
      described_class.enqueue_status_checks
    end

    it 'doesnt enqueue a job for an canceled external transfer from 10 days ago' do
      external_xfer.update(status: 'canceled')
      expect(external_xfer.persisted?).to eq true
      expect(Transfers::UpdaterJob).to_not receive(:perform_later)
      described_class.enqueue_status_checks
    end

    it 'doesnt enqueue a job for a returned external transfer from 10 days ago' do
      external_xfer.update(status: 'returned')
      expect(external_xfer.persisted?).to eq true
      expect(Transfers::UpdaterJob).to_not receive(:perform_later)
      described_class.enqueue_status_checks
    end
  end
end

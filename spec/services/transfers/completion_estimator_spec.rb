require 'rails_helper'

RSpec.describe Transfers::CompletionEstimator do
  let(:goal) { build(:goal) }
  let(:counterparty) { build(:counterparty) }
  let(:account) { create(:account) }

  let(:xfer) do
    build(
      :transfer,
      process_on: process_on,
      to: account,
      from: counterparty,
      account: account
    )
  end
  let(:process_on) { Date.current }
  let(:subject) { described_class.new(transfer: xfer) }

  let(:new_hold) { Transfers::CompletionEstimator::NEW_HOLD_DAYS }
  let(:normal_hold) { Transfers::CompletionEstimator::NORMAL_HOLD_DAYS }
  let(:processing_hold) { Transfers::CompletionEstimator::PROCESSING_DAYS }

  describe '#estimate' do
    it 'returns nil if process at isnt set' do
      xfer.process_on = nil
      expect(subject.estimate).to eq nil
    end

    it 'returns the beginning of the day of the process_on if the xfer is a book' do
      xfer.from = account
      xfer.to = goal
      xfer.provider = 'book'
      expect(subject.estimate).to eq process_on.beginning_of_day
    end

    it 'returns the day of the process_on if the xfer is outgoing ach' do
      xfer.from = account
      xfer.to = counterparty
      expect(subject.estimate).to eq process_on.beginning_of_day
    end

    context 'when the transfer has an effective_date' do
      let(:a_monday) { Date.parse('2020-12-07') }
      let(:xfer) do
        build(
          :transfer,
          process_on: process_on,
          to: account,
          from: counterparty,
          effective_date: a_monday
        )
      end

      it 'returns the expected date from the transfer effective date' do
        expect(subject.estimate.to_date).to eq a_monday + 3.days
      end
    end

    context 'when the transfer has a transaction_appeared_at' do
      let(:a_tuesday) { Date.parse('2020-12-08') }
      let(:xfer) do
        build(
          :transfer,
          process_on: process_on,
          to: account,
          from: counterparty,
          transaction_appeared_at: a_tuesday
        )
      end

      it 'returns the transaction appeared at timestamp' do
        expect(subject.estimate.to_date).to eq a_tuesday
      end
    end

    context 'when the transfer is not processed but is due to process today' do
      let(:a_friday) { Date.parse('2020-12-11') }
      let(:weekend) { 2.days }
      let(:xfer) do
        build(
          :transfer,
          service: Transfer::DEFAULT_SERVICE,
          process_on: a_friday,
          to: account,
          from: counterparty
        )
      end

      before { Timecop.freeze(a_friday) }
      after { Timecop.return }

      context 'todays batch has run' do
        let!(:batch) do
          create :batch_tracker,
                 scope: BatchTracker::GLOBAL_BATCH_KEY,
                 batch_type: BatchTracker::STANDARD_TRANSFER_KEY,
                 schedule_date: a_friday
        end

        it 'calculates from tomorrow' do
          expect(subject.estimate.to_date).to eq a_friday + weekend + 4.days
        end
      end

      context 'todays batch has not run' do
        it 'calculates from today' do
          expect(subject.estimate.to_date).to eq a_friday + weekend + 3.days
        end
      end
    end
  end
end

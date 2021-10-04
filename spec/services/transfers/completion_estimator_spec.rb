require 'rails_helper'

RSpec.describe Transfers::CompletionEstimator do
  let(:goal) { build(:goal) }
  let(:counterparty) { build(:counterparty) }
  let(:account) { create(:account, :miser) }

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
      let(:xfer) do
        build(
          :transfer,
          process_on: process_on,
          to: account,
          from: counterparty,
          effective_date: '2020-12-07'
        )
      end

      context 'and the account has a long hold' do
        it 'returns the expected date from the transfer effective date' do
          expect(subject.estimate.to_date).to eq Date.parse('2020-12-14')
        end
      end

      context 'and the account has a short hold' do
        before { account.update(created_at: 45.days.ago) }

        it 'returns the expected date from the transfer effective date' do
          expect(subject.estimate.to_date).to eq Date.parse('2020-12-09')
        end
      end
    end

    context 'for an account under the age threshold' do
      it 'returns the expected date for a `realtime` external transfer before cutoff' do
        Timecop.freeze(DateTime.parse('2020-11-12 8:00:00 UTC')) do
          expected = DateTime.parse('2020-11-23 00:00:00')

          expect(subject.estimate.to_date).to eq expected.to_date
        end
      end

      it 'returns the expected date for a `realtime` external transfer after cutoff' do
        Timecop.freeze(DateTime.parse('2020-11-12 21:00:00 UTC')) do
          expected = DateTime.parse('2020-11-24 21:00:00') # ends on a weekend

          expect(subject.estimate.to_date).to eq expected.to_date
        end
      end

      it 'returns the expected date for a scheduled transfer' do
        Timecop.freeze(DateTime.parse('2020-11-12 8:00:00 UTC')) do
          new_date = DateTime.parse('2020-11-16 00:00:00 UTC')
          xfer.process_on = new_date

          expected = Date.parse('2020-11-25')
          expect(subject.estimate.to_date).to eq expected
        end
      end

      it 'returns the expected date for a transfer scheduled for tomorrow' do
        Timecop.freeze(DateTime.parse('2020-11-12 8:00:00 UTC')) do
          new_date = DateTime.parse('2020-11-13 00:00:00 UTC')
          xfer.process_on = new_date

          expected = DateTime.parse('2020-11-24 00:00:00')
          expect(subject.estimate.to_date).to eq expected.to_date
        end
      end
    end
  end
end

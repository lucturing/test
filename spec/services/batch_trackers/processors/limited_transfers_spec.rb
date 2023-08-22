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
      context 'job enqueuing' do
        include ActiveJob::TestHelper

        it 'enqueues the submission of the transfers' do
          expect { subject.send_batch }.to have_enqueued_job(
            Transfers::SubmittalJob
          ).with(transfer_id: xfer.id)
        end

        after do
          clear_enqueued_jobs
          clear_performed_jobs
        end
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
          source: account
        )
      end
    end

    describe '#handle_limit_violation' do
      let!(:xfer2) do
        create(
          :transfer,
          from: cp,
          to: account,
          creator: account.users.first,
          amount_in_cents: 20,
          process_on: Date.current,
          batch_tracker: batch,
          limit_type: 'ach_debit'
        )
      end
      it 'updates the batch notes' do
        expect(subject).to receive(:limit_violations).and_return %w[day week]
        expect { subject.handle_limit_violation }.to change(batch, :notes)
          .from(nil)
          .to('Account exceeds day, week limit(s) - canceling batch transfers')
      end

      it 'cancels the transfers in the batch' do
        expect(subject.to_process.to_a).to match_array([xfer, xfer2])
        expect(xfer.status).to_not eq 'canceled'
        expect(xfer2.status).to_not eq 'canceled'
        expect(subject).to receive(:limit_violations).and_return %w[day week]
        subject.handle_limit_violation
        expect(xfer.reload.status).to eq 'canceled'
        expect(
          xfer.error_message
        ).to eq 'The account for this transfer has exceeded your transfer limit. Please reschedule this transfer for another day or reach out to your Concierge for assistance.'
        expect(xfer2.reload.status).to eq 'canceled'
        expect(
          xfer2.error_message
        ).to eq 'The account for this transfer has exceeded your transfer limit. Please reschedule this transfer for another day or reach out to your Concierge for assistance.'
      end
    end

    describe '#limit_violations' do
      let!(:xfer2) do
        create(
          :transfer,
          from: cp,
          to: account,
          creator: account.users.first,
          amount_in_cents: 1_100_000,
          process_on: Date.current,
          limit_type: 'ach_debit',
          batch_tracker: batch
        )
      end
      it 'returns the periods of violation' do
        expect(subject.limit_violations).to eq %w[day week]
      end
    end

    describe '#velocity_for' do
      let!(:xfer2) do
        create(
          :transfer,
          from: cp,
          to: account,
          creator: account.users.first,
          amount_in_cents: 100,
          process_on: 2.days.ago,
          processed_at: 2.days.ago,
          limit_type: 'ach_debit'
        )
      end
      let!(:xfer3) do
        create(
          :transfer,
          from: cp,
          to: account,
          creator: account.users.first,
          amount_in_cents: 20,
          process_on: Date.current,
          batch_tracker: batch,
          limit_type: 'ach_debit'
        )
      end
      let!(:xfer4) do
        create(
          :transfer,
          from: account,
          to: cp,
          creator: account.users.first,
          amount_in_cents: 50,
          process_on: Date.current,
          batch_tracker: batch,
          limit_type: 'ach_credit'
        )
      end

      it 'returns the expected amount' do
        expect(subject.velocity_for('day')).to eq 30
      end
    end

    describe '#limit_for' do
      it 'asks the account for its restriction object' do
        expect(account).to receive(:limit_restriction_for).with(
          period: 'day',
          limit_type: subject.limit_type
        ).and_return build(:limit_restriction)
        expect(Canary::Escalations::Sre).to_not receive(:notify)
        subject.limit_for('day')
      end

      context 'no limit' do
        before do
          expect(account).to receive(:limit_restriction_for).with(
            period: 'day',
            limit_type: subject.limit_type
          ).and_return nil
        end

        it 'updates the batch notes' do
          expect { subject.limit_for('day') }.to change(batch, :notes)
            .from(nil)
            .to('Account has no limit restriction for day. Please action now')
        end

        it 'notifies SRE if the limit restriction doesnt exist' do
          expect(Canary::Escalations::Sre).to receive(:notify).with(
            'Account has no limit restriction for day. Please action now',
            {
              account_id: account.id,
              limit_type: subject.limit_type,
              period: 'day',
              batch_id: batch.id
            }
          )
          subject.limit_for('day')
        end
      end
    end
  end
end

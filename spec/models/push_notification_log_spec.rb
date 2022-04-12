# == Schema Information
#
# Table name: push_notification_logs
#
#  id             :bigint           not null, primary key
#  payload        :jsonb            not null
#  receipt        :jsonb
#  response       :jsonb            not null
#  token          :string           not null
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  push_rollup_id :integer
#

require 'rails_helper'

RSpec.describe PushNotificationLog, type: :model do
  describe '#enqueue_receipt_check' do
    include ActiveJob::TestHelper

    let(:rollup) { build(:push_rollup) }
    let(:log) do
      PushNotificationLog.new(
        payload: {},
        response: {},
        token: 'Exponent_stuff'
      )
    end

    it 'runs on create' do
      log.push_rollup = rollup
      expect(log).to receive(:enqueue_receipt_check)
      log.save
    end

    it 'returns nil if the log doesnt have a push rollup associated' do
      expect(PushNotifications::ReceiptCheckJob).to_not receive(:perform_later)
      expect(log.enqueue_receipt_check).to eq nil
    end

    it 'enqueues the receipt job if it has a rollup' do
      Timecop.freeze do
        rollup.save!
        log.save!
        expect do
          log.update(push_rollup_id: rollup.id)
          log.enqueue_receipt_check
        end.to have_enqueued_job(PushNotifications::ReceiptCheckJob).with(
          id: log.reload.id
        )
      end
    end

    after do
      clear_enqueued_jobs
      clear_performed_jobs
    end
  end
end

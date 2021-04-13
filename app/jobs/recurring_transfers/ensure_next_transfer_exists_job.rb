module RecurringTransfers
  class EnsureNextTransferExistsJob < ActiveJob::Base
    queue_as :urgent

    def perform(id:)
      rt = RecurringTransfer.find(id)
      raise SafeJobRetryError unless rt
      return unless rt.active?
      rt.create_next_transfer

      if rt.reload.transfers.where('process_at > ?', Time.now.utc)
           .not_canceledwhere.not(status: 'canceled').empty?
        Raven.capture_message(
          'Recurring Transfer not generating next instance',
          extra: { recurring_transfer_id: rt.id }
        )
      end
    end
  end
end

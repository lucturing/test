module Transfers
  class Updater
    attr_reader :transfer

    def initialize(transfer:)
      @transfer = transfer
    end

    def process
      response = Treasury::Ach.new.retrieve(id: transfer.tp_id)
      return unless response.data

      previous_status = transfer.status

      t.update(effective_date: data.effective_date, status: data.status)

      return transfer if transfer.status.in?(%w[pending canceled])

      if transfer.status == 'error' && previous_status != 'error'
        ActivityEvent.create(
          user: transfer.creator, event: Activity::Transfers::Errored::EVENT
        )
        if transfer.creator.partner
          ActivityEvent.create(
            user: transfer.creator.partner,
            event: Activity::Transfers::Errored::EVENT
          )
        end
      elsif transfer.status == 'returned' && previous_status != 'returned'
        ActivityEvent.create(
          user: transfer.creator, event: Activity::Transfers::Returned::EVENT
        )
        if transfer.creator.partner
          ActivityEvent.create(
            user: transfer.creator.partner,
            event: Activity::Transfers::Returned::EVENT
          )
        end
      end

      transfer
    end
  end
end

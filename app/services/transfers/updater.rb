module Transfers
  class Updater
    attr_reader :transfer

    def initialize(transfer:)
      @transfer = transfer
    end

    def treasury_data
      @treasury_data ||=
        if HiddenTemple::Client.online?
          Treasury::Ach.new.retrieve(id: transfer.tp_id) # run this here just to make sure it doesnt error in code
          OpenStruct.new(
            data:
              OpenStruct.new(HiddenTemple::Ach.new(transfer: transfer).retrieve)
          )
        else
          Treasury::Ach.new.retrieve(id: transfer.tp_id)
        end
    end

    def process
      data = treasury_data.data
      return unless data && data.status

      previous_status = transfer.status

      transfer.update(effective_date: data.effective_date, status: data.status)

      return transfer if transfer.status.in?(%w[pending canceled])

      if transfer.status == 'error' && previous_status != 'error'
        ActivityEvent.create(
          user: transfer.creator,
          event: Activity::Transfers::Errored::EVENT,
          meta: { id: transfer.id }
        )
        if transfer.creator.partner
          ActivityEvent.create(
            user: transfer.creator.partner,
            event: Activity::Transfers::Errored::EVENT,
            meta: { id: transfer.id }
          )
        end
      elsif transfer.status == 'returned' && previous_status != 'returned'
        ActivityEvent.create(
          user: transfer.creator, event: Activity::Transfers::Returned::EVENT
        )
        if transfer.creator.partner
          ActivityEvent.create(
            user: transfer.creator.partner,
            event: Activity::Transfers::Returned::EVENT,
            meta: { id: transfer.id }
          )
        end
      end

      transfer
    end
  end
end

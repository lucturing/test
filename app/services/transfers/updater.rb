module Transfers
  class Updater
    attr_reader :transfer

    def initialize(transfer:)
      @transfer = transfer
    end

    def treasury_data
      @treasury_data ||=
        if transfer.ach?
          if HiddenTemple::Client.online?
            # run this here just to make sure it doesnt error in code
            transfer.vault_client.ach_api.get(id: transfer.tp_id)
            OpenStruct.new(HiddenTemple::Ach.new(transfer: transfer).retrieve)
          else
            transfer.vault_client.ach_api.get(id: transfer.tp_id)&.data
          end
        elsif transfer.external_book?
          if HiddenTemple::Client.online?
            # run this here just to make sure it doesnt error in code
            transfer.vault_client.book_api.get(id: transfer.tp_id)&.data
            OpenStruct.new(HiddenTemple::Book.new(transfer: transfer).retrieve)
          else
            transfer.vault_client.book_api.get(id: transfer.tp_id)&.data
          end
        end
    end

    def process
      data = treasury_data
      return unless data && data.status

      previous_status = transfer.status
      effective_date =
        if transfer.ach?
          data.effective_date
        elsif transfer.external_book?
          transfer.created_at.to_date
        end

      transfer.update(
        effective_date: effective_date,
        status: data.status,
        tp_error: data.error
      )

      if transfer.external_book? &&
           !transfer.status.in?(%w[sent error canceled])
        UpdaterJob
          .set(wait_until: 30.seconds.from_now)
          .perform_later(transfer_id: transfer.id)
      end

      return transfer if transfer.status.in?(%w[pending canceled])

      if transfer.status == 'error' && previous_status != 'error'
        case transfer.context
        when PaySomeone::Query::CONTEXT
          ActivityEvent.create(
            user: transfer.creator,
            event: Activity::PaySomeone::Error::EVENT,
            meta: {
              id: transfer.id,
              source_type: 'transfer'
            }
          )
        else
          ActivityEvent.create(
            user: transfer.creator,
            event: Activity::Transfers::Errored::EVENT,
            meta: {
              id: transfer.id
            }
          )
        end
      elsif transfer.status == 'returned' && previous_status != 'returned'
        case transfer.context
        when PaySomeone::Query::CONTEXT
          ActivityEvent.create(
            user: transfer.creator,
            event: Activity::PaySomeone::Returned::EVENT,
            meta: {
              id: transfer.id,
              source_type: 'transfer'
            }
          )
        else
          ActivityEvent.create(
            user: transfer.creator,
            event: Activity::Transfers::Returned::EVENT,
            meta: {
              id: transfer.id
            }
          )
        end
      end

      transfer
    end
  end
end

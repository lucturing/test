module Accounts
  class RecurringStreamUpserter
    attr_reader :account, :data

    def initialize(account:, data:)
      @data = OpenStruct.new(data)
      @account = account
    end

    def item
      @item ||=
        RecurringItemStream.find_or_initialize_by(
          source: account,
          stream_id: stream_id
        )
    end

    def process
      return nil if data.category == 'credit card payment'
      RedisMutex.with_lock("account.recurring_stream_upserter.#{account.id}") do
        already_exists = item.persisted?
        begin
          item.update(params)
        rescue ActiveRecord::RecordNotUnique
          @item =
            RecurringItemStream.find_or_initialize_by(
              source: account,
              stream_id: stream_id
            )
          already_exists = true
          item.update(params)
        end
        trans =
          Tran.where(
            id:
              if data.transaction_ids.present?
                data.transaction_ids
              else
                item.transaction_ids
              end
          )

        should_run_predictions =
          trans.exists?(recurring_item_stream_id: nil) && already_exists &&
            item.reload.prediction_item
        trans.update_all(recurring_item_stream_id: item.id)
        item.prediction_item.run_predict if should_run_predictions
      end
    rescue RedisMutex::LockError
      return nil
    end

    # right now this limits to 1 stream per vendor per account.
    def stream_id
      "#{account.id}-#{data.merchant_name.parameterize}"
    end

    def params
      {
        flow: data.flow,
        average_amount_in_cents: data.average_amount_in_cents,
        category: [data.category],
        description:
          data.description.present? ? data.description : data.merchant_name,
        first_date: data.first_date,
        frequency: data.frequency,
        is_active: data.is_active,
        last_amount_in_cents: data.last_amount_in_cents,
        last_date: data.last_date,
        merchant_name: data.merchant_name,
        status: data.status,
        transaction_ids: data.transaction_ids
      }
    end
  end
end

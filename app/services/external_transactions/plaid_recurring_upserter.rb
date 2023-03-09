module ExternalTransactions
  class PlaidRecurringUpserter
    attr_reader :source, :data

    def initialize(source:, data:)
      @data = OpenStruct.new(data)
      @source = source
    end

    def item
      @item ||=
        RecurringItemStream.find_or_initialize_by(stream_id: data.stream_id)
    end

    def process
      item.update(params)
    rescue ActiveRecord::RecordNotUnique
      existing = RecurringItemStream.find_by(stream_id: data.stream_id)
      existing.update(params) if existing
    end

    def params
      {
        source: source,
        account_id: data.account_id,
        category: data.category,
        category_id: data.category_id,
        description: data.description,
        merchant_name: data.merchant_name || data.description,
        first_date: data.first_date,
        last_date: data.last_date,
        frequency: data.frequency,
        transaction_ids: data.transaction_ids,
        average_amount_in_cents:
          (BigDecimal(data.average_amount['amount'].round(2).to_s) * 100).to_i,
        last_amount_in_cents:
          (BigDecimal(data.last_amount['amount'].round(2).to_s) * 100).to_i,
        is_active: data.is_active,
        status: data.status,
        personal_finance_primary_category:
          if data.personal_finance_category
            data.personal_finance_category['primary']
          else
            nil
          end,
        personal_finance_detailed_category:
          if data.personal_finance_category
            data.personal_finance_category['detailed']
          else
            nil
          end
      }
    end
  end
end

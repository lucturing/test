module IncomingAches
  class Sync
    include ApplicationHelper
    attr_reader :account_id, :from, :to

    def initialize(account_id: nil, from: nil, to: nil)
      @account_id = account_id
      @from = from || 1.year.ago.to_date
      @to = to
    end

    def account
      return nil unless account_id.present?

      @account ||= Account.find_by(id: account_id)
    end

    def process
      data.map do |d|
        e = enrichment_data.select do |t|
          t.id.to_s == d['id'].to_s
        end.first

        Upserter.new(data: d, account:, enrichment: e).process
      end
    end

    def enrichment_data
      return @enrichment_data if @enrichment_data

      iad_data = data.map do |d|
        dd = OpenStruct.new(d)
        OpenStruct.new(
          id: dd.id,
          original_name: "#{dd.company_name} #{dd.sec_code} #{dd.company_desc}",
          amount_in_cents: dollars_to_cents_int(dd.amount)
        )
      end

      @enrichment_data = Transactions::Bureau.new.enrich(data: iad_data)&.data
    end

    def data
      @data ||= if HiddenTemple::Client.online?
                  HiddenTemple::IncomingAch.new.all(
                    from:,
                    to:,
                    account_id: account&.tp_id
                  )
                else
                  Vault::Client.new.incoming_ach_api.all(
                    from:,
                    to:,
                    account_id: account&.tp_id
                  )
                end
    end
  end
end

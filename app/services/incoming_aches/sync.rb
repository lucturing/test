module IncomingAches
  class Sync
    attr_reader :account_id, :from, :to

    def initialize(account_id: nil, from: nil, to: nil)
      @account_id = account_id
      @from = from || 1.year.ago.to_date
      @to = to
    end

    def account
      return nil unless account_id
      @account ||= Account.find_by(id: account_id)
    end

    def process
      data.map { |d| Upserter.new(data: d, account: account).process }
    end

    def data
      @data ||=
        Vault::Client.new.incoming_ach_api.all(
          from: from,
          to: to,
          account_id: account&.tp_id
        )
    end
  end
end

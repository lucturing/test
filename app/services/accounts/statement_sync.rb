module Accounts
  class StatementSync
    attr_reader :account

    def self.enqueue_all
      Account
        .not_closed
        .pluck(:id)
        .map { |id| Accounts::StatementSyncJob.perform_later(account_id: id) }
    end

    def initialize(account:)
      @account = account
    end

    # current assumes monthly
    def process(
      from: 1.month.ago.beginning_of_month,
      to: 1.month.ago.beginning_of_month
    )
      get_statements(from: from, to: to).map { |data| upsert(data: data) }
    end

    private

    def upsert(data:)
      d = OpenStruct.new(data)
      date = Date.parse("#{d[:date]}-01").end_of_month
      existing = Statement.find_by(date: date, scope: d.type, account: account)

      if existing
        existing.update(url: d.url)
        existing # return the object
      else
        statement =
          account.statements.create(date: date, url: d.url, scope: d.type)
        # statement.notify_owners if statement.persisted? # turn off for now
      end
    end

    def get_statements(from:, to:)
      d = from
      statements = []
      while d <= to
        statements << statement_for(date: d)
        d += 1.month
      end
      statements.compact
    end

    def statement_for(date:)
      response =
        account.vault_client.statement_api.get(id: account.tp_id, date: date)

      response.success? ? response.data : nil
    end
  end
end

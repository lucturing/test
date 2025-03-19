module Statements
  class GenerateJob < ActiveJob::Base
    queue_as :low

    def perform(
      account_id: nil,
      month: 1.month.ago.month,
      year: 1.month.ago.year
    )
      if account_id
        account = Account.find(account_id)
        generator = Statements::TpGenerator.new(
          account:,
          month:,
          year:
        )
        generator.process(notify_owners: true)

        unless generator.statement.url.present?
          ErrorLog.create(
            message: "Failed to generate statement for account #{account.id}",
            data: generator.response,
            source: account
          )
        end
      else
        Statement.enqueue_all_account_monthly_statements(
          month:,
          year:
        )
      end
    end
  end
end

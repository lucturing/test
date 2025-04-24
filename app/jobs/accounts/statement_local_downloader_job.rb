module Accounts
  class StatementLocalDownloaderJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      account = Account.find_by(id:)
      root = '/Users/kevin/Downloads/statement-backup'
      return unless account.statements.monthly.present?

      `mkdir -p #{root}/#{account.tp_id}`
      account.statements.monthly.each do |statement|
        next unless statement.url.present?

        `curl -o #{root}/#{account.tp_id}/#{statement.date}.pdf "#{statement.display_url}"`
      end
    end
  end
end

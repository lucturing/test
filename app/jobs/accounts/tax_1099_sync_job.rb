module Accounts
  class Tax1099SyncJob < ActiveJob::Base
    queue_as :urgent

    def perform(id:)
      account = Account.find_by(id: id)
      filing_year = TaxFiling.current_filing_year

      r =
        account.vault_client.statement_api.client.get(
          resource:
            "/account/#{account.tp_id}/statement?type=1099&year=#{filing_year}"
        )
      if r.data.url
        file_name =
          "#{SecureRandom.hex(8)}-#{account.tp_id}-pm-#{filing_year}.pdf"
        file_path = "#{Rails.root}/tmp/#{file_name}"
        `curl -u #{ENV.fetch('TP_FBO_KEY')}:#{ENV.fetch('TP_FBO_SECRET')} #{r.data.url} -o #{file_path}`
        temp_file = File.open("#{Rails.root}/tmp/#{file_name}")
        uploader =
          SecureFiles::StatementsUploader.new(
            file: temp_file,
            file_name: file_name
          )
        response = uploader.process
        if response
          statement =
            Statement.create(
              account: account,
              date: "#{filing_year}-12-31",
              scope: 'tax_document',
              url: file_name,
              name:
                "#{filing_year} 1099-INT (#{account.mask.to_s.rjust(4, '0')})"
            )
          unless statement.persisted?
            raise Exception.new('1099 sync failed for account')
          end
        end
      else
        ErrorLog.create(
          message: 'No 1099 found for account',
          data: {
            id: id
          },
          no_notify: true
        )
      end
    end
  end
end

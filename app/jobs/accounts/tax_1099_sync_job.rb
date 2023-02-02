module Accounts
  class Tax1099SyncJob < ActiveJob::Base
    queue_as :urgent

    def perform(id:)
      account = Account.find_by(id: id)

      r =
        account.vault_client.statement_api.client.get(
          resource: "/account/#{account.tp_id}/statement?type=1099&year=2022"
        )
      if r.data.url
        file_name = "#{SecureRandom.hex(8)}-#{account.tp_id}-pm-2022.pdf"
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
              date: '2022-12-31',
              scope: 'monthly_statement',
              url: file_name,
              name: '2022 1099-INT'
            )
          raise Exception.new('KEVIN THIS FAILED') unless statement.persisted?
        end
      else
        raise Exception.new('KEVIN THIS FAILED') unless statement.persisted?
      end
    end
  end
end

module Vault
  module Interfaces
    module Treasury
      class Transaction < Base
        RESOURCE = '/account'
        RESOURCE_SUFFIX = 'transaction'
        PAGE_SIZE = 100

        # to date is non-inclusive. if you provide 12/31 it only includes <= 12/30
        def get(account_id:, from:, to: nil)
          resource = "#{RESOURCE}/#{account_id}/#{RESOURCE_SUFFIX}"

          url =
            "#{resource}?page_size=#{PAGE_SIZE}&from_date=#{
              from.strftime('%Y-%m-%d')
            }"
          url += "&to_date=#{to.strftime('%Y-%m-%d')}" if to
          Rails.logger.debug url
          response = client.get(resource: url)
          transactions = []
          if response.data&.data && response.data.data != []
            (transactions << response.data.data).flatten!
          end
          while response.data&.page_next.present?
            url = response.data.page_next.split('treasuryprime.com')[1]
            Rails.logger.debug url
            response = client.get(resource: url)
            if response.data&.data && response.data.data != []
              (transactions << response.data.data).flatten!
            end
          end
          transactions
        end
      end
    end
  end
end

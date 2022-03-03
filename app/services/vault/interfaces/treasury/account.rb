module Vault
  module Interfaces
    module Treasury
      class Account < Base
        RESOURCE = '/account'

        def get(id:)
          client.get(resource: "#{RESOURCE}/#{id}")
        end

        def request_unlock(id:)
          client.patch(resource: "#{RESOURCE}/#{id}", data: { locked: false })
        end

        def request_lock(id:, reason:)
          client.patch(
            resource: "#{RESOURCE}/#{id}",
            data: {
              locked: true,
              reason: reason
            }
          )
        end

        def request_close(id:)
          client.patch(
            resource: "#{RESOURCE}/#{id}",
            data: {
              status: 'close_pending'
            }
          )
        end

        def all
          accounts = []
          response = client.get(resource: RESOURCE)

          if response.data&.data && response.data.data != []
            accounts << response.data.data
            accounts.flatten!
          end

          while response.data&.page_next.present?
            url = response.data.page_next.split('treasuryprime.com')[1]
            response = client.get(resource: url)

            if response.data&.data && response.data.data != []
              accounts << response.data.data
              accounts.flatten!
            end
          end

          accounts
        end

        # this is the end of day balance per day. to_date non-inclusive
        def daily_balance(id:, from_date:, to_date:)
          client.get(
            resource: "#{RESOURCE}/#{id}/daily_balance",
            data: {
              from_date: from_date.iso8601,
              to_date: to_date.iso8601
            }
          )
        end

        # this is the average balance per month
        def average_balance(id:)
          client.get(resource: "#{RESOURCE}/#{id}/average_balance")
        end
      end
    end
  end
end

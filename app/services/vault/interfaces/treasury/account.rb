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

        def request_lock(id:)
          client.patch(resource: "#{RESOURCE}/#{id}", data: { locked: true })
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

        def daily_balance(id:, from_date:, to_date:)
          client.get(
            resource: "#{RESOURCE}/#{id}/daily_balance",
            data: {
              from_date: from_date.iso8601,
              to_date: to_date.iso8601
            }
          )
        end

        def average_balance(
          id:,
          month: Date.current.month,
          year: Date.current.year
        )
          date =
            Date.parse(
              "#{year}-#{month.to_s.length == 1 ? "0#{month}" : month}-01"
            )
          client.get(
            resource: "#{RESOURCE}/#{id}/average_balance",
            data: {
              month: "#{date.year}-#{date.strftime('%m')}"
            }
          )
        end
      end
    end
  end
end

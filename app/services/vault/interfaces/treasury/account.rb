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
              status: 'close-pending'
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
      end
    end
  end
end

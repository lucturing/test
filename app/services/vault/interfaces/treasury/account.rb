module Vault
  module Interfaces
    module Treasury
      class Account < Base
        RESOURCE = '/account'
        LOGGING_ON = false

        def get(account:)
          if LOGGING_ON && account.try(:persisted?)
            ExternalApiLog.create(
              source: account,
              service: 'tp',
              code: 'account.get'
            )
          end
          client.get(resource: "#{RESOURCE}/#{account.tp_id}")
        end

        def update_user_data(account:, data:)
          client.patch(
            resource: "#{RESOURCE}/#{account.tp_id}",
            data: {
              userdata: data
            }
          )
        end

        def request_unlock(account:)
          if LOGGING_ON && account.try(:persisted?)
            ExternalApiLog.create(
              source: account,
              service: 'tp',
              code: 'account.unlock'
            )
          end
          client.patch(
            resource: "#{RESOURCE}/#{account.tp_id}",
            data: {
              locked: false
            }
          )
        end

        def request_lock(account:, reason:)
          if LOGGING_ON && account.try(:persisted?)
            ExternalApiLog.create(
              source: account,
              service: 'tp',
              code: 'account.lock'
            )
          end
          client.patch(
            resource: "#{RESOURCE}/#{account.tp_id}",
            data: {
              locked: true,
              reason:
            }
          )
        end

        def request_close(account:)
          if LOGGING_ON && account.try(:persisted?)
            ExternalApiLog.create(
              source: account,
              service: 'tp',
              code: 'account.close'
            )
          end
          client.patch(
            resource: "#{RESOURCE}/#{account.tp_id}",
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
        def daily_balance(account:, from_date:, to_date:)
          if LOGGING_ON && account.try(:persisted?)
            ExternalApiLog.create(
              source: account,
              service: 'tp',
              code: 'account.daily_balance'
            )
          end
          client.get(
            resource: "#{RESOURCE}/#{account.tp_id}/daily_balance",
            data: {
              from_date: from_date.iso8601,
              to_date: to_date.iso8601
            }
          )
        end

        # this is the average balance per month
        def average_balance(account:)
          if LOGGING_ON && account.try(:persisted?)
            ExternalApiLog.create(
              source: account,
              service: 'tp',
              code: 'account.average_balance'
            )
          end
          client.get(resource: "#{RESOURCE}/#{account.tp_id}/average_balance")
        end
      end
    end
  end
end

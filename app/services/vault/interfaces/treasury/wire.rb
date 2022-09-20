module Vault
  module Interfaces
    module Treasury
      class Wire < Base
        RESOURCE = '/wire'

        def get(id:)
          client.get(resource: "#{RESOURCE}/#{id}")
        end

        def all(status: nil, counterparty_id: nil)
          filter_by =
            { status: status, counterparty_id: counterparty_id }.compact
              .to_query.gsub(/^(.+)/, '?\1')

          client.get(resource: "#{RESOURCE}#{filter_by}")
        end

        def create(
          account_id:,
          amount_in_cents:,
          counterparty_id:,
          idempotency_key:,
          instructions: nil
        )
          client.post(
            resource: RESOURCE,
            data: {
              account_id: account_id,
              amount: '%.2f' % (amount_in_cents.to_f / 100),
              counterparty_id: counterparty_id,
              idempotency_key: idempotency_key,
              instructions: instructions&.first(140)
            }
          )
        end

        def cancel(id:)
          client.patch(
            resource: "#{RESOURCE}/#{id}",
            data: {
              status: 'canceled'
            }
          )
        end
      end
    end
  end
end

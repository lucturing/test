module Vault
  module Interfaces
    module Sardine
      class Feedback < Base
        RESOURCE = '/v1/feedbacks'

        # Defining this method reather than aliasing to make rspec instance doubles happy
        def card_tx_posted(params:)
          transfer_posted(params: params)
        end

        def transfer_posted(params:)
          params = OpenStruct.new(params)

          post_feedback(params, status: 'settled')
        end

        def transfer_chargeback(params:)
          params = OpenStruct.new(params)
          post_feedback(params, status: 'ach_chargeback')
        end

        def transfer_canceled(params:)
          params = OpenStruct.new(params)
          post_feedback(params, status: 'canceled')
        end

        def post_feedback(params, status:)
          client.post(
            resource: RESOURCE,
            data: {
              sessionKey: params.session_key,
              customer: {
                id: params.user_id.to_s
              },
              transaction: {
                id: params.transaction_id.to_s,
                createdAtMillis: in_milliseconds(params.created_at)
              },
              feedback: {
                id: params.transaction_id.to_s,
                status: status,
                reason: params.r_code,
                timeMillis: in_milliseconds(params.tx_created_at)
              }
            }
          )
        end
      end
    end
  end
end

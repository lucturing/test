module AccountApplications
  module Updaters
    module Tp
      class Default
        attr_reader :account_application
        attr_accessor :account

        delegate :vault_client, to: :account_application
        delegate :data, to: :response, allow_nil: true

        def initialize(account_application:)
          @account_application = account_application
        end

        def process
          unless data&.status
            enqueue_later
            return
          end

          RedisMutex.with_lock(
            "#{self.class}#process.#{account_application.id}"
          ) { handle_response }
        rescue RedisMutex::LockError
          enqueue_later
        end

        def response
          return @response if @response
          if account_application.tp_id
            @response ||=
              account_application.vault_client.apply_api.get(
                id: account_application.tp_id
              )
          elsif account_application.status.in?(
                [
                  Treasury::Utils::REJECTED_STATUS,
                  Treasury::Utils::MANUAL_REVIEW
                ]
              )
            @response =
              OpenStruct.new(
                data: OpenStruct.new(status: account_application.status)
              )
          end
        end

        def handle_response
          if data.status == Treasury::Utils::REJECTED_STATUS
            Responders::Rejected.new(
              account_application: account_application,
              data: data
            ).process
          elsif data.status == Treasury::Utils::MANUAL_REVIEW
            Responders::ManualReview.new(
              account_application: account_application,
              data: data
            ).process
          elsif data.account_id
            Responders::Approved.new(
              account_application: account_application,
              data: data
            ).process
          else
            enqueue_later
          end
        end

        def enqueue_later
          UpdaterJob
            .set(wait_until: 30.seconds.from_now)
            .perform_later(id: account_application.id)
        end
      end
    end
  end
end

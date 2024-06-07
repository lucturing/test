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
            @response ||= account_application.tp_response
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

        def responder_class
          case data.status
          when Treasury::Utils::REJECTED_STATUS
            if account_application.additional?
              Responders::Additional::Rejected
            else
              Responders::Additional::Rejected
            end
          when Treasury::Utils::MANUAL_REVIEW
            if account_application.additional?
              Responders::Additional::ManualReview
            else
              Responders::Additional::ManualReview
            end
          else
            if account_application.additional?
              Responders::Additional::Approved
            else
              Responders::Additional::Approved
            end
          end
        end

        def handle_response
          action_now =
            data.status.in?(
              [Treasury::Utils::REJECTED_STATUS, Treasury::Utils::MANUAL_REVIEW]
            ) || data.account_id

          if action_now
            responder_class.new(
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

module Astra
  module Routines
    class Updater
      include Astra::Vaultable
      include Astra::Authorizable

      attr_reader :routine, :user, :errors

      delegate :transfer, to: :routine

      def initialize(routine:)
        @routine = routine
        @user = transfer&.creator
        @errors = []
      end

      def process
        ensure_authorization

        if response.success? && response.data.id
          if update_params['status'] != routine.status
            handle_cancelation if requires_cancelation?
          end
          routine.update(update_params)
        end
      end

      def response
        @response ||=
          vault_client.astra_routines_api.get(
            id: routine.astra_id,
            access_token: user.astra_access_token
          )
      end

      def update_params
        @update_params ||= ObjectMapper.map_to_local_schema(data: response.data)
      end

      def canceler
        return false unless requires_cancelation?
        @canceler ||=
          Transfers::Canceler.new(
            transfer: routine.transfer,
            by_user: false,
            reason: 'Astra routine status changed'
          )
      end

      # https://docs.astra.finance/reference/routine-statuses
      def requires_cancelation?
        update_params['status'].in?(
          %w[
            requires_user_verification
            pending_account_authorization
            user_suspended
            cancelled
            failed
          ]
        )
      end

      def handle_cancelation
        canceler.process
        if transfer.reload.status != 'canceled'
          ErrorLog.create(
            location: "#{self.class.name}#handle_tp_response",
            message:
              'TP ACH could not be canceled from Astra Routine status change',
            data: response.data.to_h,
            source: transfer,
            escalation: ErrorLog::SRE_ESCALATION
          )
        end
      end
    end
  end
end

module Astra
  module Routines
    class Updater
      include Astra::Vaultable
      include Astra::Authorizable

      attr_reader :routine, :user, :errors

      delegate :transfer, :astra_transfer, to: :routine

      def initialize(routine:)
        @routine = routine
        @user = transfer&.creator
        @errors = []
      end

      def process
        ensure_authorization
        return false if errors.any?

        if upstream_data.present?
          if update_params[:status] != routine.status
            handle_cancelation if requires_cancelation?
          end
          routine.update(update_params)
        end
      end

      def upstream_data
        @upstream_data ||= routine.upstream_data
      end

      def update_params
        @update_params ||= ObjectMapper.map_to_local_schema(data: upstream_data)
      end

      # https://docs.astra.finance/reference/routine-statuses
      def requires_cancelation?
        transfer.reload.status != 'canceled' &&
          update_params[:status].in?(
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
        return false unless requires_cancelation?

        # Allow transfer update to run and trigger cancelation if necessary
        Astra::Transfers::Updater.new(astra_transfer: astra_transfer).process

        if transfer.reload.status != 'canceled'
          ErrorLog.create(
            location: "#{self.class.name}#handle_cancelation",
            message:
              'TP ACH could not be canceled from Astra Routine status change',
            data: upstream_data.to_h,
            source: transfer,
            escalation: ErrorLog::SRE_ESCALATION
          )
        end
      end
    end
  end
end

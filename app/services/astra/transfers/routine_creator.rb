module Astra
  module Transfers
    class RoutineCreator < Base
      # this is used to get information about the transfer object in Astra
      # and attach it to a Routine created from a transfer we processed.

      attr_reader :astra_user_id, :astra_resource_id, :errors

      def initialize(astra_user_id:, astra_resource_id:)
        @astra_user_id = astra_user_id
        @astra_resource_id = astra_resource_id # the upstream transfer id
        @errors = []
      end

      def user
        @user ||= User.find_by(astra_id: astra_user_id)
      end

      def process
        unless user
          ErrorLog.create(
            location: "#{self.class.name}#process",
            message: 'User could not be located from Astra',
            data: {
              astra_user_id: astra_user_id,
              astra_resource_id: astra_resource_id
            },
            escalation: ErrorLog::SRE_ESCALATION
          )
          return false
        end

        ensure_authorization

        unless response.success? && response.data.id
          ErrorLog.create(
            location: "#{self.class.name}#process",
            message: 'Astra routine could not be located for this webhook.',
            data:
              response.data.to_h.merge(
                {
                  astra_user_id: astra_user_id,
                  astra_resource_id: astra_resource_id
                }
              ),
            source: transfer,
            escalation: ErrorLog::SRE_ESCALATION
          )
          return false
        end

        if astra_transfer.save
          StatusChangeHandler.new(astra_transfer: astra_transfer).process
        else
          ErrorLog.create(
            location: "#{self.class.name}#process",
            message: 'AstraTransfer could not be created',
            data:
              response.data.to_h.merge(
                {
                  astra_user_id: astra_user_id,
                  astra_resource_id: astra_resource_id,
                  errors: astra_transfer.errors.full_messages
                }
              ),
            source: transfer,
            escalation: ErrorLog::SRE_ESCALATION
          )
        end
      end

      def astra_transfer
        @astra_transfer ||=
          AstraTransfer.new(
            Astra::Transfers::ObjectMapper
              .map_to_local_schema(data: response.data)
              .merge(routine: local_routine)
          )
      end

      def response
        @response ||=
          vault_client.astra_transfers_api.get(
            id: astra_resource_id,
            access_token: user.astra_access_token
          )
      end

      def local_routine
        return nil unless response.data.routine_id
        @local_routine ||=
          AstraRoutine.find_by(astra_id: response.data.routine_id)
      end
    end
  end
end

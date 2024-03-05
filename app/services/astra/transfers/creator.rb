module Astra
  module Transfers
    class Creator
      include Astra::Vaultable
      include Astra::Authorizable
      attr_reader :data, :user, :errors

      def initialize(data:, user:)
        @data = OpenStruct.new(data)
        @user = user
        @errors = []
      end

      def process
        RedisMutex.with_lock(
          "astra-transfers-creator.process.#{data&.id || user.id}"
        ) do
          if existing_transfer
            Updater.new(astra_transfer: existing_transfer, data: data).process
          else
            create_new
          end

          astra_transfer
        rescue RedisMutex::LockError
          # Another process is already handling this resource
        end
      end

      def existing_transfer
        @existing_transfer ||= AstraTransfer.find_by(astra_id: data.id)
      end

      def astra_transfer
        @astra_transfer ||=
          AstraTransfer.new(
            Astra::Transfers::ObjectMapper
              .map_to_local_schema(data: data)
              .merge(astra_routine: local_routine)
          )
      end

      def local_routine
        return nil unless data.routine_id
        @local_routine ||= AstraRoutine.find_by(astra_id: data.routine_id)
      end

      def create_new
        begin
          unless astra_transfer.save
            ErrorLog.create(
              location: "#{self.class.name}#process",
              message: 'AstraTransfer could not be created',
              data:
                data.to_h.merge(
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
          unless astra_transfer.astra_routine.present?
            ErrorLog.create(
              location: "#{self.class.name}#process",
              message: 'AstraTransfer has no routine',
              data:
                data.to_h.merge(
                  {
                    astra_user_id: astra_user_id,
                    astra_resource_id: astra_resource_id,
                    errors: astra_transfer.errors.full_messages
                  }
                ),
              source: astra_transfer,
              escalation: ErrorLog::SRE_ESCALATION
            )
            return false
          end
          StatusChangeHandler.new(astra_transfer: astra_transfer).process

          if astra_transfer.reload.status.in?(
               [AstraTransfer::PENDING_STATUS, AstraTransfer::PROCESSED_STATUS]
             )
            ia = fee_charger.process
            if fee_charger.errors.present?
              ErrorLog.create(
                location: "#{self.class.name}#create_new",
                message: 'Astra Transfer failed to charge a fee',
                data: fee_charger.errors,
                source: astra_transfer,
                escalation: ErrorLog::SRE_ESCALATION
              )
            else
              ia.process(delay_until: 10.seconds.from_now)
            end
          end
        rescue ActiveRecord::RecordNotUnique
          AstraTransfer.find_by(astra_id: data.id)
        end
      end

      def fee_charger
        @fee_charger ||=
          InternalAdjustments::ChargeCreator.new(
            source: astra_transfer.astra_routine.transfer,
            billing_account: astra_transfer.astra_routine.transfer.account,
            ikey:
              "astra-transfer-fee-#{astra_transfer.astra_routine.transfer.id}"
          )
      end
    end
  end
end

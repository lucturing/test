module Mutations
  module Admin
    class PromoteIncomingAchDatum < BaseMutation
      description 'Promotes an Incoming ACH Datum to a PaycheckStream'

      argument :id,
               ID,
               required: true,
               description: 'The ID of the Incoming ACH Datum being promoted'

      field :paycheck_stream,
            Types::AdminPaycheckStreamType,
            null: true,
            description: 'The PaycheckStream that was created'
      field :errors, [Types::ErrorType], null: true

      def resolve(id:)
        if current_admin.blank?

          return OpenStruct.new(
            paycheck_stream: nil,
            errors: [error_response('admin', 'must be signed in')]
          )

        end

        AdminLog.create(
          action: self.class.name,
          params: {
            id:
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )

        incoming_ach_datum = IncomingAchDatum.find(id)
        if incoming_ach_datum.blank?

          return OpenStruct.new(
            paycheck_stream: nil,
            errors: [error_response('incoming_ach_datum', 'not found')]
          )
        end

        if incoming_ach_datum.paycheck_stream.present?
          return OpenStruct.new(
            paycheck_stream: nil,
            errors: [error_response('incoming_ach_datum',
                                    'already has a paycheck stream')]
          )
        end

        detector = IncomingAches::PaycheckDetector.new(
          incoming_ach_datum:,
          force_detection: true
        )
        upserter = PaycheckStreams::Upserter.new(
          incoming_ach_datum:, paycheck_detector: detector
        )
        upserter.process
        OpenStruct.new(
          paycheck_stream: upserter.stream,
          errors: upserter.errors.map do |e|
                    error_response('paycheck_stream', e)
                  end
        )
      end
    end
  end
end

module Resolvers
  class PaymentCompletionEstimate < BaseResolver
    argument :from_id,
             ID,
             required: true,
             description: 'Zeta ID of the pay-from entity'
    argument :from_type,
             String,
             required: true,
             description: 'Zeta classname of the pay-from entity'
    argument :to_id,
             ID,
             required: true,
             description: 'Zeta ID of the recipient entity'
    argument :to_type,
             String,
             required: true,
             description: 'Zeta classname of the recipient entity'
    argument :service,
             Types::Enum::TransferServiceType,
             required: false,
             description:
               'Either "standard" or "sameday" ACH. Defaults to "standard"'
    argument :send_on,
             GraphQL::Types::ISO8601Date,
             description: 'Date the payment will be sent',
             required: true
    argument :process_now,
             Boolean,
             description:
               'Whether the payment will be processed immediately or not',
             required: false

    type Types::PaymentCompletionEstimateType, null: true

    def resolve(
      from_id:,
      from_type:,
      to_id:,
      to_type:,
      send_on:,
      service: 'standard',
      process_now: false
    )
      @send_on = send_on
      @from_id = from_id
      @from_type = from_type
      @to_id = to_id
      @to_type = to_type
      @service = service
      @process_now = process_now

      OpenStruct.new(
        adjusted_send_on: estimator.adjusted_send_on,
        start_date: estimator.from,
        end_date: estimator.to,
        payment_method: payment_method,
        service: payment_service,
        errors: []
      )
    rescue ActiveRecord::RecordNotFound,
           Payments::CompletionEstimator::CalculationError => e
      OpenStruct.new(
        adjusted_send_on: nil,
        start_date: nil,
        end_date: nil,
        payment_method: nil,
        service: nil,
        errors: [formatted_error(e)]
      )
    end

    private

    attr_reader :send_on,
                :from_id,
                :from_type,
                :to_id,
                :to_type,
                :service,
                :process_now

    def payment_service
      service if payment_method.in?(%w[ach check_issue])
    end

    def estimator
      @estimator ||=
        Payments::CompletionEstimator.new(
          send_on: send_on,
          payment_method: payment_method,
          service: service,
          process_now: process_now
        )
    end

    def payment_method
      if to_type == 'BillCounterparty'
        to.payment_method
      else
        transfer = ::Transfer.new(from: from, to: to)
        ::Transfers::ProviderDeriver.which_for(transfer)
      end
    end

    def from
      @from ||= from_type.constantize.find_by!(id: from_id)
    end

    def to
      @to ||= to_type.constantize.find_by!(id: to_id)
    end

    def formatted_error(e)
      if e.is_a?(Payments::CompletionEstimator::CalculationError)
        { path: %w[attributes payment_method], message: e.to_s }
      elsif @to.blank?
        { path: %w[attributes to], message: 'Could not be found' }
      elsif @from.blank?
        { path: %w[attributes from], message: 'Could not be found' }
      else
        ErrorLog.create(
          location: "#{self.class}#resolve",
          message: "Encountered an unknown error: #{e}",
          data: {
            from_id: from_id,
            from_type: from_type,
            to_id: to_id,
            to_type: to_type,
            send_on: send_on,
            service: 'standard',
            user_id: current_user.id
          }
        )
        {
          path: ['attributes'],
          message: 'Encountered an unknown error. Please try again shortly.'
        }
      end
    end
  end
end

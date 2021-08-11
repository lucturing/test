module BillPayments
  class Registerer
    DATE_BASED_ERROR = 'cannot be made on start date'
    LIMIT_ERROR = 'amount exceeds the transaction limit'
    RETRY_DAY_LIMIT = 5

    attr_reader :payment

    def initialize(payment:)
      @payment = payment
    end

    def process(retry_date_errors: false)
      if payment.send_date <= Date.current
        payment.update(tp_status: 'canceled', will_deliver: false)
        return false
      end
      response =
        payment.vault_client.bill_payment_api.create(params: payment.tp_params)

      if response.data&.id.present?
        payment.update_from_tp_data(response.data)
        payment.update(will_deliver: true)
      elsif response.data&.error.present?
        err = response.data.error.to_s
        if err.include?(DATE_BASED_ERROR)
          retry_date_errors ? retry_registration : raise_error(err)
        else
          raise_error(err)
        end
      else
        raise_error('could not be registered')
      end
      payment
    end

    def retry_registration
      retry_count = 0
      while retry_count < RETRY_DAY_LIMIT && payment.tp_id.nil?
        retry_count += 1
        payment.update(send_date: payment.send_date + retry_count.days)

        begin
          process(retry_date_errors: false)
        rescue BillPaymentRegistrationError => e
          # let it run through the loop
        end
      end
    end

    def raise_error(err)
      payment.update(will_deliver: false)
      raise BillPaymentRegistrationError.new(
              "BillPayment ##{payment.id} - #{err}"
            )
    end
  end
end

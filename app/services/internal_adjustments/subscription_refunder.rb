module InternalAdjustments
  class SubscriptionRefunder
    attr_reader :subscription, :errors

    def initialize(subscription:)
      @subscription = subscription
      @errors = []
    end

    def ia
      @ia ||=
        InternalAdjustment.new(
          source: subscription,
          from: InternalAccount.fees_account,
          to: subscription.billing_account,
          amount_in_cents: refund_amount_in_cents,
          realized_amount_in_cents: refund_amount_in_cents,
          creator: Admin.system_account,
          code: Fee::SUBSCRIPTION_INVOICE_FEE_RETURN_KEY,
          reason: 'cancelation',
          idempotency_key: "subscription-refund-#{subscription.id}"
        )
    end

    def refund_amount_in_cents
      @refund_amount_in_cents ||=
        Subscriptions::RefundCalculator.new(subscription: subscription)
          .amount_in_cents
    end

    def process
      unless ia.amount_in_cents > 0
        @errors << { field: 'amount_in_cents', error: 'Amount is invalid' }
      end
      unless ia.from.present?
        @errors << {
          field: 'from',
          error: 'Zeta operational account is not configured'
        }
      end
      unless ia.to.open?
        @errors << { field: 'to', error: 'Account is not open' }
      end
      return false unless errors.empty?

      saved =
        begin
          ia.save
        rescue ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid
          @errors << {
            field: 'idempotency_key',
            error: 'Has already been used before'
          }
          return false
        end

      unless saved
        ia
          .errors
          .messages
          .map do |attr, value|
            @errors << { field: attr.to_s, error: value.join(', ') }
          end
        return false
      end

      ia.processor.process
      if ia.processor.errors.empty?
        return true
      else
        ia.cancel(reason: ia.processor.errors.map(&:values).flatten.join(', '))
        return false
      end
    end
  end
end

module InternalAdjustments
  class ChargeCreator
    ASTRA_MINIMUM_FEE = 50
    attr_reader :source, :creator, :ia, :errors, :billing_account, :ikey

    def initialize(source:, creator: nil, billing_account: nil, ikey: nil)
      @source = source
      @billing_account = billing_account || source.account
      @creator = creator || Admin.system_account
      @ikey = ikey || default_ikey
      @errors = []
    end

    def process
      unless ia.to.present?
        @errors << {
          field: 'to',
          error: 'Zeta operational account is not configured'
        }
      end
      unless ia.amount_in_cents > 0
        @errors << { field: 'amount_in_cents', error: 'Amount is invalid' }
      end

      return nil unless errors.empty?

      saved =
        begin
          ia.save
        rescue ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid
          @errors << {
            field: 'idempotency_key',
            error: 'Has already been used before'
          }
          false
        end
      if saved
        return ia
      else
        ia
          .errors
          .messages
          .map do |attr, value|
            @errors << { field: attr.to_s, error: value.join(', ') }
          end
        nil
      end
    end

    def fee_is_percentage?
      type_code.in?([Fee::FOREIGN_TRANSACTION_KEY])
    end

    def chargable_amount
      if type_code == Fee::ASTRA_ACH_CREDIT_FEE_KEY
        # need to reverse math the percentage to figure out the original amount
        # the fee was based around to get the diff - thats the fee amount.
        original_amount =
          (source.amount_in_cents / (1.00 - Fee::FEES[type_code])).to_i
        fee_amount = original_amount - source.amount_in_cents
        if fee_amount >= ASTRA_MINIMUM_FEE
          fee_amount
        else
          ASTRA_MINIMUM_FEE # minimum $0.50 fee
        end
      elsif fee_is_percentage?
        (source.amount_in_cents * Fee::FEES[type_code]).ceil.abs
      elsif source.is_a?(SubscriptionInvoice)
        source.amount_in_cents
      else
        Fee::FEES[type_code] || 0
      end
    end

    def type_code
      @type_code ||=
        if source.is_a?(Transfer) && source.wire?
          Fee::WIRE_KEY
        elsif source.is_a?(Transfer) && source.check?
          Fee::CHECK_ISSUE_KEY
        elsif source.is_a?(Transfer) && source.astra? &&
              source.astra_transfer_type == Transfer::ASTRA_ACH_CREDIT_CODE
          Fee::ASTRA_ACH_CREDIT_FEE_KEY
        elsif source.is_a?(Transfer) && source.astra? &&
              source.astra_transfer_type ==
                Transfer::ASTRA_CARD_TO_CARD_DEPOSIT_CODE
          # same fee as credit for the time being
          Fee::ASTRA_ACH_CREDIT_FEE_KEY
        elsif source.is_a?(CardEvent) &&
              source.trace.chargeable_foreign_atm_transaction?
          Fee::FOREIGN_OUT_OF_NETWORK_ATM_KEY
        elsif source.is_a?(CardEvent) &&
              !source.trace.chargeable_foreign_atm_transaction? &&
              source.is_out_of_network_atm?
          Fee::OUT_OF_NETWORK_ATM_KEY
        elsif source.is_a?(CardEvent) &&
              source.trace.chargeable_foreign_transaction?
          Fee::FOREIGN_TRANSACTION_KEY
        elsif source.is_a?(TaxFiling) && source.successful?
          Fee::PREMIUM_TAXES_FEE
        elsif source.is_a?((SubscriptionInvoice))
          Fee::SUBSCRIPTION_INVOICE_FEE_KEY
        elsif source.is_a?(CardIssueRecord)
          Fee::CARD_REPLACEMENT_KEY
        else
          nil
        end
    end

    def reason
      return nil unless source.is_a?((SubscriptionInvoice))
      source.subscription.code
    end

    def ia
      @ia ||=
        InternalAdjustment.new(
          source: source,
          from: billing_account,
          to: InternalAccount.fees_account,
          amount_in_cents: chargable_amount,
          realized_amount_in_cents: chargable_amount,
          creator: creator,
          code: type_code,
          reason: reason,
          idempotency_key: ikey
        )
    end

    def default_ikey
      @default_ikey ||= "#{type_code}-#{source.class}-#{source.id}"
    end
  end
end

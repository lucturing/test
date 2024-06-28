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
      @errors << { field: 'amount_in_cents', error: 'Amount is invalid' } unless ia.amount_in_cents > 0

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
      return ia if saved

      ia
        .errors
        .messages
        .map do |attr, value|
          @errors << { field: attr.to_s, error: value.join(', ') }
        end
      nil
    end

    def fee_is_percentage?
      type_code.in?([Fee::FOREIGN_TRANSACTION_KEY, Fee::ASTRA_ACH_CREDIT_FEE_KEY])
    end

    def chargable_amount
      if type_code == Fee::ASTRA_ACH_CREDIT_FEE_KEY
        fee = if source.try(:astra_deposit?)
                # Astra deposit transfers have a fee based on the original amount
                (source.amount_in_cents * Fee::FEES[type_code]).round.abs
              else
                # For withdrawals, need to reverse math the percentage to figure out the original
                # amount the fee was based around to get the diff - thats the fee amount.
                original_amount =
                  (source.amount_in_cents / (1.00 - Fee::FEES[type_code])).to_i
                original_amount - source.amount_in_cents
              end
        # minimum $0.50 fee
        [fee, ASTRA_MINIMUM_FEE].max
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
        elsif source.is_a?(SubscriptionInvoice)
          Fee::SUBSCRIPTION_INVOICE_FEE_KEY
        elsif source.is_a?(CardIssueRecord)
          Fee::CARD_REPLACEMENT_KEY
        end
    end

    def reason
      return nil unless source.is_a?(SubscriptionInvoice)

      source.subscription.code
    end

    def ia
      @ia ||=
        InternalAdjustment.new(
          source:,
          from: billing_account,
          to: InternalAccount.fees_account,
          amount_in_cents: chargable_amount,
          realized_amount_in_cents: chargable_amount,
          creator:,
          code: type_code,
          reason:,
          idempotency_key: ikey
        )
    end

    def default_ikey
      @default_ikey ||= "#{type_code}-#{source.class}-#{source.id}"
    end
  end
end

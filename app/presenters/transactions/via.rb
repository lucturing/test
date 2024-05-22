module Transactions
  class Via
    attr_reader :user, :tran
    delegate :transfer,
             :card,
             :bill_payment,
             :check_deposit,
             to: :tran,
             allow_nil: true

    def self.for(tran:, user:)
      new(user: user, tran: tran).present
    end

    def initialize(user:, tran:)
      @user = user
      @tran = tran
    end

    def present
      case tran.transaction_type
      when Tran::TRANSFER_TYPE
        {
          name: transfer_via_name,
          id: transfer.id,
          type: tran.transaction_type,
          user_has_access: true
        }
      when Tran::CHECK_DEPOSIT_TYPE
        {
          name: 'See check',
          id: check_deposit.id,
          type: tran.transaction_type,
          user_has_access: true
        }
      when Tran::CARD_TYPE
        return unless card.present?
        if card.companion?
          {
            name:
              "#{card.companion.first_name.possessive} #{card.virtual? ? 'virtual card' : 'card'}",
            id: card.id,
            type: tran.transaction_type,
            user_has_access: card.user_id == user.id
          }
        else
          {
            name:
              "#{card.user.first_name.possessive} #{card.virtual? ? 'virtual card' : 'card'}",
            id: card.id,
            type: tran.transaction_type,
            user_has_access: card.user_id == user.id
          }
        end
      when Tran::BILLPAY_TYPE
        return unless bill_payment.present? && transfer.present?
        payment_type =
          bill_payment.payable? ? " #{bill_payment.payment_method}" : ''
        {
          name:
            "#{bill_payment.frequency.humanize.capitalize}#{payment_type} payment",
          id: transfer.id,
          type: Tran::TRANSFER_TYPE,
          user_has_access: true
        }
      when Tran::PAYDAY_TYPE
        return unless transfer.present? && transfer.from_automation_instance?
        {
          name: 'Paycheck Automation',
          id: transfer.source.id,
          type: Tran::PAYDAY_TYPE,
          user_has_access: transfer.account.users.include?(user)
        }
      when Tran::FEE_TYPE
        source_xfer = transfer.source.source
        if source_xfer.is_a?(Transfer)
          {
            name: transfer_via_name(source_xfer),
            id: source_xfer.id,
            type: Tran::TRANSFER_TYPE,
            user_has_access: source_xfer.account.users.include?(user)
          }
        end
      else
        nil
      end
    end

    def transfer_via_name(xfer = transfer)
      if transfer.paysomeone?
        if transfer.ach?
          'See ACH payment'
        elsif transfer.check?
          'See check payment'
        else
          "See #{transfer.provider} payment"
        end
      elsif transfer.astra?
        if transfer.recurring_transfer_id.present?
          "See #{transfer.frequency.humanize(capitalize: false)} ⚡️ transfer"
        else
          # no recurring transfer means its an instant.
          'See one-time ⚡️ transfer'
        end
      elsif transfer.zeta_pay?
        'Zeta Pay'
      else
        "See #{transfer.frequency.humanize(capitalize: false)} transfer"
      end
    end
  end
end

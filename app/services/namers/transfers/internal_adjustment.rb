module Namers
  module Transfers
    class InternalAdjustment < Base
      include ApplicationHelper

      VIP_TX_NAME = 'VIP Interest Payment'
      INTEREST_TX_NAME = 'Zeta Interest Payment'

      attr_reader :adjustment

      delegate :code,
               :subcode,
               :referrer_name,
               :source,
               :referred_name,
               :to_type,
               to: :adjustment

      def adjustment
        @adjustment ||= transfer.root_adjustment
      end

      def name
        if code == 'interest_disbursement'
          subcode == 'vip' ? VIP_TX_NAME : INTEREST_TX_NAME
        elsif code == Fee::CHECK_ISSUE_KEY
          'Check issue fee'
        elsif code == Fee::CHECK_ISSUE_RETURN_KEY
          'Check issue fee refund'
        elsif code == Referrals::Payout::REFERRED_CODE
          referrer_name = source&.referral_link&.owner&.first_name
          if referrer_name
            "Referral bonus from #{referrer_name}"
          else
            'Referral bonus'
          end
        elsif code == Referrals::Payout::REFERRER_CODE
          referred_name = source&.referred_name
          referred_name ? "Referral bonus: #{referred_name}" : 'Referral bonus'
        elsif code == 'marketing_promo'
          'Zeta Promo Bonus'
        elsif code == Fee::ASTRA_ACH_CREDIT_FEE_KEY
          'Instant transfer fee'
        elsif code == Fee::WIRE_KEY
          'Zeta Wire Fee'
        elsif code == Fee::WIRE_RETURN_KEY
          'Zeta Wire Fee Return'
        elsif code == Fee::OUT_OF_NETWORK_ATM_KEY
          'Out-of-network ATM Fee'
        elsif code == Fee::OUT_OF_NETWORK_ATM_RETURN_KEY
          'Out-of-network ATM Fee Return'
        elsif code == Fee::FOREIGN_OUT_OF_NETWORK_ATM_KEY
          'Out-of-network ATM Fee'
        elsif code == Fee::FOREIGN_OUT_OF_NETWORK_ATM_RETURN_KEY
          'Out-of-network ATM Fee Return'
        elsif code == Fee::FOREIGN_TRANSACTION_KEY
          'Foreign Transaction Fee'
        elsif code == Fee::FOREIGN_TRANSACTION_RETURN_KEY
          'Foreign Transaction Fee Return'
        elsif code == Fee::PREMIUM_TAXES_FEE
          'Taxes+'
        elsif code == Fee::SUBSCRIPTION_INVOICE_FEE_KEY
          'Zeta+'
        elsif code == Fee::CARD_REPLACEMENT_KEY
          'Card Replacement Fee'
        elsif code == Fee::CARD_REPLACEMENT_RETURN_KEY
          'Card Replacement Fee Return'
        elsif to_type == 'Account'
          'Zeta Deposit'
        else
          'Zeta Fee'
        end
      end

      def description
        if code == Fee::SUBSCRIPTION_INVOICE_FEE_KEY
          t = source.subscription.billing_account.joint? ? 'joint' : 'personal'
          f = source.subscription.yearly? ? 'yearly' : 'monthly'
          "Zeta+ #{f} #{t} subscription fee"
        elsif code == Fee::ASTRA_ACH_CREDIT_FEE_KEY
          'Instant transfer fee'
        elsif code == Fee::ASTRA_ACH_CREDIT_FEE_RETURN_KEY
          'Instant transfer fee return'
        else
          ''
        end
      end

      def predictive_name
        name
      end
    end
  end
end

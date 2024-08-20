module Types
  module Union
    class InternalAdjustmentSource < Types::Union::Base
      description 'Objects that are the from or to of internal adjustment objects'
      possible_types Types::AccountType,
                     Types::InternalAccountType,
                     Types::TransferType,
                     Types::CardEventType,
                     Types::AdminReferralLogType,
                     Types::SubscriptionInvoiceType,
                     Types::CardIssueRecordType,
                     Types::InternalAdjustmentType,
                     Types::AdminTraceType,
                     Types::BillingSubscriptionType,
                     Types::TaxFilingType

      def self.resolve_type(object, _context)
        case object
        when Account
          Types::AccountType
        when InternalAccount
          Types::InternalAccountType
        when Transfer
          Types::TransferType
        when CardEvent
          Types::CardEventType
        when ReferralLog
          Types::AdminReferralLogType
        when SubscriptionInvoice
          Types::SubscriptionInvoiceType
        when CardIssueRecord
          Types::CardIssueRecordType
        when Trace
          Types::AdminTraceType
        when InternalAdjustment
          Types::InternalAdjustmentType
        when Subscription
          Types::BillingSubscriptionType
        when TaxFiling
          Types::TaxFilingType
        end
      end
    end
  end
end

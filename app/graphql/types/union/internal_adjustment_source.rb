class Types::Union::InternalAdjustmentSource < Types::Union::Base
  description 'Objects that are the from or to of internal adjustment objects'
  possible_types Types::AccountType,
                 Types::InternalAccountType,
                 Types::TransferType,
                 Types::CardEventType,
                 Types::AdminReferralLogType,
                 Types::SubscriptionInvoiceType,
                 Types::CardIssueRecordType,
                 nil

  def self.resolve_type(object, _context)
    if object.is_a? Account
      Types::AccountType
    elsif object.is_a? InternalAccount
      Types::InternalAccountType
    elsif object.is_a? Transfer
      Types::TransferType
    elsif object.is_a? CardEvent
      Types::CardEventType
    elsif object.is_a? ReferralLog
      Types::AdminReferralLogType
    elsif object.is_a? SubscriptionInvoice
      Types::SubscriptionInvoiceType
    elsif object.is_a? CardIssueRecord
      Types::CardIssueRecordType
    end
  end
end

class Types::Union::AutomationSourceType < Types::Union::Base
  description 'The type of object that spawned an automation or suggestion'

  possible_types Types::DisbursementEffectType,
                 Types::RecurringTransferType,
                 Types::RecurringItemStreamType, # DEPRECATED
                 Types::TransactionType,
                 Types::PaycheckStreamType

  def self.resolve_type(object, _context)
    if object.is_a? AutomationDisbursement
      Types::DisbursementEffectType
    elsif object.is_a? RecurringTransfer
      Types::RecurringTransferType
    elsif object.is_a? RecurringItemStream
      Types::RecurringItemStreamType
    elsif object.is_a? Tran
      Types::TransactionType
    elsif object.is_a? PaycheckStream
      Types::PaycheckStreamType
    end
  end
end

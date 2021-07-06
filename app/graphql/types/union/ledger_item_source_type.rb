class Types::Union::LedgerItemSourceType < Types::Union::Base
  description 'Objects that are the source of ledger item'
  possible_types Types::TransactionType, Types::ActivityEventType

  def self.resolve_type(object, context)
    if object.is_a? Tran
      Types::TransactionType
    elsif object.is_a? ActivityEvent
      Types::ActivityEventType
    end
  end
end

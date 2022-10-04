class Types::Union::NoteSource < Types::Union::Base
  description 'Objects that can have notes attached to them'
  possible_types Types::GoalType,
                 Types::TransactionType,
                 Types::TransferType,
                 Types::BillType

  def self.resolve_type(object, context)
    if object.is_a? Goal
      Types::GoalType
    elsif object.is_a? Tran
      Types::TransactionType
    elsif object.is_a? Bill
      Types::BillType
    elsif object.is_a? Transfer
      Types::TransferType
    end
  end
end

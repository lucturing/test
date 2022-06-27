class Types::Union::TransferrableSource < Types::Union::Base
  description 'Objects that are the from or to of transfer objects'
  possible_types Types::AccountType,
                 Types::BillReserveType,
                 Types::GoalType,
                 Types::CounterpartyType,
                 Types::InternalAccountType

  def self.resolve_type(object, context)
    if object.is_a? Account
      Types::AccountType
    elsif object.is_a? Goal
      Types::GoalType
    elsif object.is_a? BillReserve
      Types::BillReserveType
    elsif object.is_a? Counterparty
      Types::CounterpartyType
    elsif object.is_a? InternalAccount
      Types::InternalAccountType
    end
  end
end

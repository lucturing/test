class Types::Union::TransferrableSource < Types::Union::Base
  description 'Objects that are the from or to of transfer objects'
  possible_types Types::AccountType, Types::GoalType, Types::CounterpartyType

  def self.resolve_type(object, context)
    if object.is_a? Account
      Types::AccountType
    elsif object.is_a? Subaccount
      Types::GoalType
    elsif object.is_a? Counterparty
      Types::CounterpartyType
    end
  end
end

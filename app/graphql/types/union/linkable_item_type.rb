class Types::Union::LinkableItemType < Types::Union::Base
  description 'Objects that are linkable via Plaid'
  possible_types Types::ExternalAccountType, Types::CounterpartyType

  def self.resolve_type(object, context)
    if object.is_a? ExternalAccount
      Types::ExternalAccountType
    elsif object.is_a? Counterparty
      Types::CounterpartyType
    end
  end
end

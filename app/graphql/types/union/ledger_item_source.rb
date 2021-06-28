class Types::Union::LedgerItemSource < Types::Union::Base
  description 'Objects that are the source of ledger item'
  possible_types Types::TransactionType

  def self.resolve_type(object, context)
    Types::AccountType if object.is_a? Account
  end
end

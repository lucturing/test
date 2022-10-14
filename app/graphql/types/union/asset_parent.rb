class Types::Union::AssetParent < Types::Union::Base
  description 'Objects that are the parent of an asset'
  possible_types Types::TransactionType, Types::ProfileType, Types::TeamType

  def self.resolve_type(object, context)
    if object.is_a? Tran
      Types::TransactionType
    elsif object.is_a? Profile
      Types::ProfileType
    elsif object.is_a? Team
      Types::TeamType
    end
  end
end

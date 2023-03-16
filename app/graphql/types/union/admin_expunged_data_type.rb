class Types::Union::AdminExpungedDataType < Types::Union::Base
  description 'Objects can have data expunged by an admin'
  possible_types Types::InvitationType, Types::AdminUserType

  def self.resolve_type(object, context)
    if object.is_a? Invitation
      Types::InvitationType
    elsif object.is_a? User
      Types::AdminUserType
    end
  end
end

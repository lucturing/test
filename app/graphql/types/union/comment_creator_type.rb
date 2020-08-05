class Types::Union::CommentCreatorType < Types::Union::Base
  description 'Objects that are the creator of comments'
  possible_types Types::UserType, Types::AdminType

  def self.resolve_type(object, context)
    if object.is_a? User
      Types::UserType
    elsif object.is_a? Admin
      Types::AdminType
    end
  end
end

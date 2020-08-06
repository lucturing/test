class Types::Union::AdminNoteSourceType < Types::Union::Base
  description 'Objects that are the sources of admin notes'
  possible_types Types::RelationshipType, Types::AdminConversationType

  def self.resolve_type(object, context)
    if object.is_a? Conversation
      Types::AdminConversationType
    elsif object.is_a? Relationship
      Types::RelationshipType
    end
  end
end

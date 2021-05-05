module Types
  module Enum
    class ConversationStatus < Base
      graphql_name 'ConversationStatus'
      description 'The possible values for conversation status'

      Conversation.statuses.values.each { |val| value val }
    end
  end
end

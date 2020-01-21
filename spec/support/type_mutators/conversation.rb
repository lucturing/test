module TypeMutators
  class Conversation
    def self.present(obj)
      {
        "id" => obj.id.to_s,
        'chatEnabled' => obj.chat_enabled,
        'sourceType' => obj.source_type,
        'sourceId' => obj.source_id,
        'comments' => []
      }
    end
  end
end
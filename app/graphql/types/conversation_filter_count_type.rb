module Types
  class ConversationFilterCountType < BaseObject
    description 'The counts for different conversation filterables at any given moment'

    field :unread_conversations, Integer, null: true
    field :in_progress_conversations, Integer, null: true
    field :waiting_on_cx, Integer, null: true
    field :waiting_on_user, Integer, null: true
    field :escalated, Integer, null: true
    field :waiting_on_product, Integer, null: true
    field :waiting_on_plaid, Integer, null: true
    field :waiting_on_tp, Integer, null: true
    field :waiting_on_pm, Integer, null: true
  end
end

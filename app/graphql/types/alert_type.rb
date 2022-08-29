module Types
  class AlertType < BaseObject
    implements Types::Interface::Model

    field :cta, String, null: true
    field :ids, [ID], null: true
    field :title, String, null: true
    field :subtitle, String, null: true
    field :event, String, null: true
    field :status, String, null: true
    field :alert_context, String, null: true

    field :actioned_at, GraphQL::Types::ISO8601DateTime, null: true
    field :created_at, GraphQL::Types::ISO8601DateTime, null: true
    field :dismissed_at, GraphQL::Types::ISO8601DateTime, null: true
    field :expires_at, GraphQL::Types::ISO8601DateTime, null: true
    field :expired_at, GraphQL::Types::ISO8601DateTime, null: true
    field :read_at, GraphQL::Types::ISO8601DateTime, null: true

    field :source_id, ID, null: true
    field :source_type, String, null: true
    field :source, Types::Union::AlertSource, null: true

    field :card_declined_reason, String, null: true
    def card_declined_reason
      @object.meta.reason
    end

    field :team_id, ID, null: true
    field :team, Types::TeamType, null: true
  end
end

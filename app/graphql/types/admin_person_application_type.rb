module Types
  class AdminPersonApplicationType < BaseObject
    description 'An application for an individual who wants to open a Zeta account'

    field :id, ID, null: true
    field :alloy_entity_token, String, null: true
    field :kyc_model, String, null: true
    field :kyc_status, String, null: true
    field :initial_kyc_status, String, null: true
    field :kyc_evaluation_token, String, null: true
    field :submitted_at, GraphQL::Types::ISO8601DateTime, null: true
    field :invalidated_at, GraphQL::Types::ISO8601DateTime, null: true
    field :kyced_at, GraphQL::Types::ISO8601DateTime, null: true
    field :account_application_ids, [ID], null: true
    field :awaiting_documentation, Boolean, null: true
    field :documentation_conversation_id, ID, null: true
    def documentation_conversation_id
      object.documentation_conversation&.id
    end

    # Don't want to break current functionality, so not doing a union type here
    field :user, Types::AdminUserType, null: true
    def user
      object.user.is_a?(User) ? object.user : nil
    end

    field :companion, Types::AdminCompanionType, null: true
    def companion
      object.companion.is_a?(Companion) ? object.companion : nil
    end
  end
end

module Types
  class PersonApplicationType < BaseObject
    description 'A person application for an individual who wants to open a Zeta account'

    field :id, ID, null: true
    field :kyc_status, String, null: true
    field :submitted_at, GraphQL::Types::ISO8601DateTime, null: true
    field :awaiting_documentation, Boolean, null: true
    field :documentation_conversation_id, ID, null: true
    def documentation_conversation_id
      object.documentation_conversation&.id
    end
    field :applicant,
          Types::Union::TransactionOwnerType,
          null: true,
          description:
            'The polymorphic object that this person application is for',
          method: :user
  end
end

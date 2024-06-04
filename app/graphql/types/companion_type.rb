module Types
  class CompanionType < BaseObject
    field :id, ID, null: true, description: 'The object ID'
    field :class_name, String, null: true, description: 'The object class name'
    def class_name
      Companion.name
    end

    field :account_id, ID, null: true
    field :account, Types::AccountType, null: true
    def account
      if current_admin.present? ||
           @object.account.user_ids.include?(current_user.id)
        @object.account
      else
        nil
      end
    end
    field :account_applications, [Types::AccountApplicationType], null: true
    field :avatar, Types::AssetType, null: true
    field :city, String, null: true
    field :created_at, GraphQL::Types::ISO8601DateTime, null: true
    field :date_of_birth, GraphQL::Types::ISO8601Date, null: true
    field :deleted_at, GraphQL::Types::ISO8601DateTime, null: true
    field :email, String, null: true
    field :first_name, String, null: true
    field :host_user_id, ID, null: true
    field :host_user, Types::UserType, null: true
    def host_user
      if current_admin.present? ||
           @object.account.user_ids.include?(current_user.id)
        @object.host_user
      else
        nil
      end
    end
    field :identity_id,
          ID,
          null: true,
          description: 'The global identity ID of this companion'
    field :last_name, String, null: true
    field :mailing_city, String, null: true
    field :mailing_state, String, null: true
    field :mailing_street_address_1, String, null: true
    field :mailing_street_address_2, String, null: true
    field :mailing_zipcode, String, null: true
    field :phone_number, String, null: true
    field :state, String, null: true
    field :street_address_1, String, null: true
    field :street_address_2, String, null: true
    field :updated_at, GraphQL::Types::ISO8601DateTime, null: true
    field :zipcode, String, null: true

    field :cards, [Types::CardType], null: true
    def cards
      if current_admin.present? ||
           @object.account.user_ids.include?(current_user.id)
        @object.cards.not_canceled
      else
        Card.none
      end
    end
  end
end

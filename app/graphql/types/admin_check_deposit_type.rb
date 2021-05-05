module Types
  class AdminCheckDepositType < BaseObject
    description 'A check deposit record'

    field :id, ID, null: true
    field :amount_in_cents, Integer, null: true
    field :to_id, ID, null: true
    field :to_type, String, null: true
    field :to, Types::Union::TransferrableSource, null: true
    field :memo, String, null: true
    field :name, String, null: true
    def name
      if @object.tp_status == 'returned'
        'Mobile Check Returned'
      else
        'Mobile Check Deposit'
      end
    end

    field :front_tp_file_id, String, null: true
    field :front_image_file_name, String, null: true
    field :back_tp_file_id, String, null: true
    field :back_image_file_name, String, null: true

    field :os_name, String, null: true
    field :os_version, String, null: true

    field :submitted_at, GraphQL::Types::ISO8601DateTime, null: true
    field :created_at, GraphQL::Types::ISO8601DateTime, null: true
    field :updated_at, GraphQL::Types::ISO8601DateTime, null: true

    field :creator_id, ID, null: true
    field :creator, Types::UserType, null: true

    field :back_image_url, String, null: true
    field :front_image_url, String, null: true
    field :tp_error, String, null: true
    field :tp_id, ID, null: true
    field :status, String, null: true
    def status
      @object.tp_status
    end

    field :completion_estimate, GraphQL::Types::ISO8601DateTime, null: true
    field :transaction_appeared_at, GraphQL::Types::ISO8601DateTime, null: true
  end
end

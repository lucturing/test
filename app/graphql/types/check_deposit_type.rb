module Types
  class CheckDepositType < BaseObject
    description 'A check deposit record'
    implements Types::Interface::Model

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

    field :submitted_at, GraphQL::Types::ISO8601DateTime, null: true

    field :created_at, GraphQL::Types::ISO8601DateTime, null: true

    field :creator_id, ID, null: true
    field :creator, Types::UserType, null: true

    field :back_image_url, String, null: true
    field :front_image_url, String, null: true
    field :tp_error, String, null: true
    field :release_status, String, null: true
    field :release_status_message, String, null: true
    field :status, String, null: true
    def status
      if @object.tp_status == CheckDeposit::OCR_FAILED_STATUS
        'error'
      else
        @object.tp_status
      end
    end

    field :completion_estimate, GraphQL::Types::ISO8601Date, null: true
    field :account, Types::AccountType, null: true
  end
end

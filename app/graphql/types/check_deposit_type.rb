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

    field :submitted_at, String, null: true
    def submitted_at
      @object.submitted_at&.iso8601
    end

    field :created_at, String, null: true
    def created_at
      @object.created_at&.iso8601
    end

    field :creator_id, ID, null: true
    field :creator, Types::UserType, null: true

    field :back_image_url, String, null: true
    field :front_image_url, String, null: true
    field :tp_error, String, null: true
    field :release_status, String, null: true
    field :release_status_message, String, null: true
    field :status, String, null: true

    field :completion_estimate, String, null: true
    def completion_estimate
      @object.completion_estimate&.iso8601
    end
  end
end

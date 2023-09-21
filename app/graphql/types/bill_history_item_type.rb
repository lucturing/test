module Types
  class BillHistoryItemType < BaseObject
    description "An item in a bill's history (either a transaction or skipped payment)"
    field :id, ID, null: true
    field :item_type, String, null: true
    field :name, String, null: true
    field :status, String, null: true
    field :date, GraphQL::Types::ISO8601Date, null: true
    field :amount_in_cents, Integer, null: true
    field :category, Types::CategoryType, null: true
    field :owner_avatar_url,
          String,
          null: true,
          description:
            'The image url of the owner avatar if there is an owner' do
      argument :size,
               Integer,
               required: false,
               description:
                 'Size in pixels you would like the image to render at',
               default_value: 120
    end

    def owner_avatar_url(size:)
      case @object.item_type
      when 'bill_payment'
        @object.bill_payment.skipped_by&.profile&.avatar&.url(
          width: size,
          height: size
        )
      when 'transaction'
        @object.tran&.owner&.profile&.avatar&.url(width: 60, height: 60)
      else
        nil
      end
    end
    field :ownership, String, null: true
    def ownership
      case @object.item_type
      when 'bill_payment'
        skipper_id = @object.bill_payment.skipped_by_id
        skipper_id === current_user.id ? 'personal' : 'partner'
      when 'transaction'
        Transactions::Ownership.new(@object&.tran, current_user).ownership
      else
        nil
      end
    end

    field :owner, Types::UserType, null: true
    def owner
      case @object.item_type
      when 'bill_payment'
        @object.bill_payment&.skipped_by
      when 'transaction'
        @object.tran&.owner
      else
        nil
      end
    end
  end
end

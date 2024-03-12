module Types
  class PendingInvitationType < BaseObject
    description 'A pending invitation for a Zeta account'

    field :id, ID, null: true

    field :phone_number_digits, String, null: true
    def phone_number_digits
      @object.phone_number.last(2)
    end

    field :sender_first_name, String, null: true
    def sender_first_name
      @object.sender.first_name
    end

    field :recipient_first_name, String, null: true
    def recipient_first_name
      @object.sender.pending_partner_first_name
    end

    field :email, String, null: true

    field :account_members, [Types::HouseholdMemberType], null: true
    def account_members
      return [] unless @object.account

      @object.account.users.map { |u| OpenStruct.new(first_name: u.first_name) }
    end
  end
end

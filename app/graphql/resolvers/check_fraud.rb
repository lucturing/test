module Resolvers
  class CheckFraud < BaseResolver
    argument :email, String, required: false
    argument :phone_number, String, required: false
    argument :user_id, ID, required: false

    field :ok, Boolean, null: true

    def resolve(email: nil, phone_number: nil, user_id: nil)
      normalized_phone_number = phone_number&.gsub(/\D+/, '')
      normalized_email = email&.downcase

      user =
        if user_id
          User.find_by(id: id)
        elsif normalized_email
          User.find_by('lower(email) = ?', normalized_email)
        elsif normalized_phone_number
          User.find_by(phone_number: normalized_phone_number)
        end

      return false unless user

      # no errors means no fraud
      Invitations::FraudValidator.new(user: user).errors.empty?
    end
  end
end

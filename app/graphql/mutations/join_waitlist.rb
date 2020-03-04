module Mutations
  class JoinWaitlist < BaseMutation
    description 'Edit an authorization pin code for the logged in user'

    argument :list, Types::Enum::Waitlist, required: true

    field :user, Types::UserType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(list:)
      return OpenStruct.new(
        user: nil,
        errors: [error_response('user', 'must be signed in')]
      ) unless current_user

      return OpenStruct.new(
        user: current_user,
        errors: []
      ) if current_user.waitlists.pluck(:name).include?(list.to_s.downcase)

      waitlist = Waitlist.find_by(name: list)

      return OpenStruct.new(
        user: nil,
        errors: [error_response('list', 'does not exist')]
      ) unless waitlist

      user_wl = current_user.user_waitlists.create(waitlist: waitlist)
      if user_wl.persisted?
        OpenStruct.new(
          user: current_user,
          errors: []
        )
      else
        OpenStruct.new(
          user: current_user,
          errors: model_errors(user_wl)
        )
      end
    end
  end
end
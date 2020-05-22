module Mutations
  class JoinWaitlist < BaseMutation
    description 'Adds a user to a waitlist'

    argument :list, Types::Enum::Waitlist, required: true

    field :user, Types::UserType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(list:)
      unless current_user
        return(
          OpenStruct.new(
            user: nil, errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      if current_user.waitlists.pluck(:name).include?(list.to_s.downcase)
        return OpenStruct.new(user: current_user, errors: [])
      end

      waitlist = Waitlist.find_by(name: list)

      unless waitlist
        return(
          OpenStruct.new(
            user: nil, errors: [error_response('list', 'does not exist')]
          )
        )
      end

      user_wl = current_user.user_waitlists.create(waitlist: waitlist)
      if user_wl.persisted?
        OpenStruct.new(user: current_user, errors: [])
      else
        OpenStruct.new(user: current_user, errors: model_errors(user_wl))
      end
    end
  end
end

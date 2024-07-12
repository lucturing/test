module Resolvers
  class AccountApplication < BaseResolver
    argument :id, ID, required: true

    type Types::AccountApplicationType, null: true

    def resolve(id:)
      return nil unless current_user
      app = current_user.account_applications.find_by(id: id)

      if app
        return app
      else
        app = ::AccountApplication.find_by(id: id)

        if app
          if app.companion? &&
               current_user.accounts.pluck(:id).include?(app.account_id)
            return app
          else
            nil
          end
        else
          nil
        end
      end
    end
  end
end

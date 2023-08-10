module Mutations
  class JoinWaitlist < BaseMutation
    description 'Adds a user to a waitlist'

    argument :list, Types::Enum::Waitlist, required: true
    argument :metadata, GraphQL::Types::JSON, required: false
    argument :team_id, ID, required: false

    field :user, Types::UserType, null: true
    field :team, Types::TeamType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(list:, team_id: nil, metadata: {})
      unless current_user
        return(
          OpenStruct.new(
            user: nil,
            team: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      member = team_id ? current_user.teams.find_by(id: team_id) : current_user
      if member.nil?
        return(
          OpenStruct.new(
            user: nil,
            team: nil,
            errors: [error_response('team', 'does not exist')]
          )
        )
      end

      if member.waitlists.pluck(:name).include?(list.to_s.downcase)
        return OpenStruct.new(user: current_user, team: nil, errors: [])
      end

      waitlist = Waitlist.find_by(name: list)

      unless waitlist
        return(
          OpenStruct.new(
            user: nil,
            team: nil,
            errors: [error_response('list', 'does not exist')]
          )
        )
      end

      signup =
        waitlist.waitlist_signups.create(
          member: member,
          metadata: metadata,
          creator: current_user
        )
      unless signup.persisted?
        return(
          OpenStruct.new(
            user: current_user,
            team: team_id ? member : nil,
            errors: model_errors(signup)
          )
        )
      end

      if member.is_a?(Team) && waitlist.automation_plus?
        has_suggestions =
          member.accounts.any? do |a|
            a.recurring_item_streams.active.paycheck_suggestions.exists?
          end

        # immediately enable features for eligible CAB & VIP members
        if has_suggestions &&
             (current_user.is_cab? || member.accounts.any?(&:is_vip?))
          plan =
            if signup.metadata.has_key?('plan')
              SubscriptionPlan.find_by(
                code: "tier_2_#{signup.metadata['plan']}"
              ) || SubscriptionPlan.default_plan
            else
              SubscriptionPlan.default_plan
            end

          Subscriptions::Creator.new(
            household: member.household,
            subscription_plan: plan,
            billing_account: member.accounts.open.first
          ).process
        else
          member.members.map do |user|
            next if user.id == current_user.id
            ActivityEvent.create(
              user: user,
              event: Activity::Waitlists::Enrolled::EVENT,
              meta: {
                waitlist_signup_id: signup.id,
                async: true
              }
            )
          end
          member.accounts.map do |a|
            PusherClient.new.trigger(
              channel: "private-accountUpdate-#{a.id}",
              message: 'account instrumented update'
            )
          end
        end
      end

      OpenStruct.new(
        user: current_user,
        team: team_id ? member.reload : nil,
        errors: []
      )
    end
  end
end

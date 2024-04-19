module Canary
  module Monitors
    module Companions
      class NewAdultChecker
        def users_to_enroll
          ::User
            .joins(:accounts)
            .merge(Account.open.not_demo)
            .left_joins(:monitoring_enrollments)
            .where(monitoring_enrollments: { enrolled_at: nil })
            .reject { |u| u.fake_partner? }
        end

        def process
          new_adults = Companion.where(date_of_birth: 18.years.ago.to_date)
          return true if new_adults.empty?
          msg = "#{new_adults.count} companions turned 18 today!"

          Escalations::Cx.notify(
            summary: msg,
            data: {
              companion_ids: new_adults.pluck(:id)
            }
          )
          Escalations::Slack.notify(msg, channel: :cx)
        end
      end
    end
  end
end

module Canary
  module Monitors
    module AccountApplications
      class OfacEnrollmentChecker
        def users_to_enroll
          ::User
            .joins(:accounts)
            .merge(Account.open.not_demo)
            .left_joins(:monitoring_enrollments)
            .where(monitoring_enrollments: { enrolled_at: nil })
            .reject { |u| u.fake_partner? }
        end

        def process
          unless users_to_enroll.count.zero?
            ids = users_to_enroll.map(&:id)
            unless ENV['SERVER_ENV'] == 'preprod'
              ErrorLog.create(
                data: {
                  ids: ids
                },
                location: self.class,
                message:
                  'Detected users that are not enrolled in ongoing OFAC screening'
              )
            end
          end
        end
      end
    end
  end
end

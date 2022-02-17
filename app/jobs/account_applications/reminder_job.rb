module AccountApplications
  class ReminderJob < ActiveJob::Base
    queue_as :low

    def perform
      send_five_day
      send_two_day
    end

    def send_five_day
      User
        .where(created_at: 5.days.ago.beginning_of_day..5.days.ago.end_of_day)
        .map do |user|
          next if user.onboarding_status.in? User::ONBOARDING_STATUSES.values
          next if user.account_applications.present? # just in case

          Mailchimp::Journeys.new(
            user: cir.user,
            journey_name: 'finish_application_reminder_pt_1'
          ).process
        end
    end

    def send_two_day
      User
        .where(created_at: 2.days.ago.beginning_of_day..2.days.ago.end_of_day)
        .map do |user|
          next if user.onboarding_status.in? User::ONBOARDING_STATUSES.values
          next if user.account_applications.present? # just in case

          Mailchimp::Journeys.new(
            user: cir.user,
            journey_name: 'finish_application_reminder_pt_2'
          ).process
        end
    end
  end
end

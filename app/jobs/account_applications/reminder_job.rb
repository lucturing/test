module AccountApplications
  class ReminderJob < ActiveJob::Base
    queue_as :low

    def cases
      {
        'finish_application_reminder_pt_8' =>
          120.days.ago.beginning_of_day..120.days.ago.end_of_day,
        'finish_application_reminder_pt_7' =>
          90.days.ago.beginning_of_day..90.days.ago.end_of_day,
        'finish_application_reminder_pt_6' =>
          60.days.ago.beginning_of_day..60.days.ago.end_of_day,
        'finish_application_reminder_pt_5' =>
          30.days.ago.beginning_of_day..30.days.ago.end_of_day,
        'finish_application_reminder_pt_4' =>
          20.days.ago.beginning_of_day..20.days.ago.end_of_day,
        'finish_application_reminder_pt_3' =>
          10.days.ago.beginning_of_day..10.days.ago.end_of_day,
        'finish_application_reminder_pt_2' =>
          5.days.ago.beginning_of_day..5.days.ago.end_of_day,
        'finish_application_reminder_pt_1' =>
          2.days.ago.beginning_of_day..2.days.ago.end_of_day
      }
    end

    def pushes
      {
        'pt_1' => 3.days.ago.beginning_of_day..3.days.ago.end_of_day,
        'pt_2' => 8.days.ago.beginning_of_day..8.days.ago.end_of_day,
        'pt_3' => 14.days.ago.beginning_of_day..14.days.ago.end_of_day,
        'pt_4' => 45.days.ago.beginning_of_day..45.days.ago.end_of_day
      }
    end

    def perform
      cases.map do |journey, range|
        send_journey(journey: journey, range: range)
      end

      pushes.map do |push_part, range|
        send_push(push_part: push_part, range: range)
      end
    end

    def send_journey(journey:, range:)
      User
        .where(created_at: range)
        .map do |user|
          next if user.onboarding_status.in? User::ONBOARDING_STATUSES.values
          next if user.account_applications.present? # just in case
          next if user.additional_owner_invitations.present?

          begin
            Mailchimp::Journeys.new(user: user, journey_name: journey).process
          rescue StandardError => e
            Raven.capture_message(e)
          end
        end
    end

    def send_push(push_part:, range:)
      User
        .where(created_at: range)
        .map do |user|
          next if user.onboarding_status.in? User::ONBOARDING_STATUSES.values
          next if user.account_applications.present? # just in case
          next if user.additional_owner_invitations.present?

          ActivityEvent.create(
            user: user,
            event: Activity::AccountApplications::Reminder::EVENT,
            meta: {
              push_part: push_part,
              async: true
            }
          )
        end
    end
  end
end

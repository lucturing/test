module Accounts
  module DirectDeposit
    class ReminderJob < ActiveJob::Base
      queue_as :low

      # creates an activity event 3 days after account opens with no dir dep
      def perform
        Account
          .fbo
          .joint
          .not_closed
          .not_pending_closure
          .where(
            created_at: 3.days.ago.beginning_of_day,
            first_direct_deposit_at: nil
          )
          .each do |account|
            account.users.each do |user|
              ActivityEvent.create(
                user: user,
                event: Activity::Accounts::DirectDeposit::Reminder::EVENT,
                meta: {
                  account_id: account.id,
                  push_part: 'pt_1'
                }
              )
            end
          end

        #creates an activity event and sends an MC email to owners on an account two days after first fund posts
        Account
          .fbo
          .joint
          .not_closed
          .not_pending_closure
          .includes(users: :accounts)
          .where(
            initially_funded_at:
              2.days.ago.beginning_of_day..2.days.ago.end_of_day,
            first_direct_deposit_at: nil
          )
          .each do |account|
            account.owners.each do |user|
              already_received =
                user
                  .accounts
                  .select do |a|
                    a.initially_funded_at &&
                      a.initially_funded_at < 2.days.ago.beginning_of_day
                  end
                  .present?

              next if already_received
              ActivityEvent.create(
                user: user,
                event: Activity::Accounts::DirectDeposit::Reminder::EVENT,
                meta: {
                  account_id: account.id,
                  push_part: 'pt_2'
                }
              )

              Mailchimp::Journeys.new(
                user: user,
                journey_name: 'direct_deposit_reminder_journey_pt1'
              ).process
            end
          end

        #creates an activity event for owners on an account with 3 deposits and no dir dep
        Account
          .fbo
          .joint
          .not_closed
          .not_pending_closure
          .where(first_direct_deposit_at: nil)
          .joins(:trans)
          .where(
            trans: {
              direct_deposit: false,
              amount_in_cents: 1..1_000_000_000
            }
          )
          .group('accounts.id')
          .having('count(account_id) = 3')
          .map do |account|
            if account.notification_meta['direct_deposit_reminder_pt_3']
                 .present?
              next
            end
            account.users.each do |user|
              ActivityEvent.create(
                user: user,
                event: Activity::Accounts::DirectDeposit::Reminder::EVENT,
                meta: {
                  account_id: account.id,
                  push_part: 'pt_3'
                }
              )
            end

            account.notification_meta['direct_deposit_reminder_pt_3'] =
              Time.current
            account.save
          end

        #creates an activity event for owners on an account funded 30 days ago with no dir dep
        Account
          .fbo
          .joint
          .not_closed
          .not_pending_closure
          .includes(users: :accounts)
          .where(
            initially_funded_at:
              30.days.ago.beginning_of_day..30.days.ago.end_of_day,
            first_direct_deposit_at: nil
          )
          .each do |account|
            next unless account.joint?

            account.owners.each do |user|
              ActivityEvent.create(
                user: user,
                event: Activity::Accounts::DirectDeposit::Reminder::EVENT,
                meta: {
                  account_id: account.id,
                  push_part: 'pt_4'
                }
              )
            end
          end

        #creates an activity event for owners on an account funded 60 days ago with no dir dep
        Account
          .fbo
          .joint
          .not_closed
          .not_pending_closure
          .includes(users: :accounts)
          .where(
            initially_funded_at:
              60.days.ago.beginning_of_day..60.days.ago.end_of_day,
            first_direct_deposit_at: nil
          )
          .each do |account|
            next unless account.joint?

            account.owners.each do |user|
              ActivityEvent.create(
                user: user,
                event: Activity::Accounts::DirectDeposit::Reminder::EVENT,
                meta: {
                  account_id: account.id,
                  push_part: 'pt_5'
                }
              )
            end
          end

        # sends a reminder email to owners on an account 75 days after account opens with no funding
        Account
          .fbo
          .joint
          .not_closed
          .not_pending_closure
          .where(
            created_at: 75.days.ago.beginning_of_day..75.days.ago.end_of_day,
            initially_funded_at: nil,
            account_type: Account::JOINT_TYPE
          )
          .each do |account|
            account.owners.each do |user|
              Mailchimp::Journeys.new(
                user: user,
                journey_name: 'direct_deposit_reminder_journey_pt4'
              ).process
            end
          end

        # sends a reminder email to applicants on an account 45 application has been started but not submitted
        ids =
          User
            .where(
              created_at: 45.days.ago.beginning_of_day..45.days.ago.end_of_day
            )
            .select { |u| u.account_applications.empty? }
            .pluck(:id)

        users = User.find(ids)
        users.each do |user|
          next unless user
          Mailchimp::Journeys.new(
            user: user,
            journey_name: 'application_not_yet_submitted_45days_vip_reminder'
          ).process
        end
      end
    end
  end
end

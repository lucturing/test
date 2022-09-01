module Accounts
  module DirectDeposit
    class ReminderJob < ActiveJob::Base
      queue_as :low

      def perform
        Account
          .fbo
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

        Account
          .fbo
          .not_closed
          .not_pending_closure
          .joins(users: :accounts)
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
            end
          end

        Account
          .fbo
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

        Account
          .fbo
          .not_closed
          .not_pending_closure
          .joins(users: :accounts)
          .where(
            initially_funded_at:
              30.days.ago.beginning_of_day..30.days.ago.end_of_day,
            first_direct_deposit_at: nil
          )
          .uniq
          .each do |account|
            next unless account.joint?

            account.users.each do |user|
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

        Account
          .fbo
          .not_closed
          .not_pending_closure
          .joins(users: :accounts)
          .where(
            initially_funded_at:
              60.days.ago.beginning_of_day..60.days.ago.end_of_day,
            first_direct_deposit_at: nil
          )
          .each do |account|
            next unless account.joint?

            account.users.each do |user|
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
      end
    end
  end
end

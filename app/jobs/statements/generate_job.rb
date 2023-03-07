module Statements
  class GenerateJob < ActiveJob::Base
    queue_as :urgent

    def perform(
      team_id: nil,
      month: 1.month.ago.month,
      year: 1.month.ago.year,
      skip_notifications: false
    )
      if team_id
        team = Team.find(team_id)
        team
          .accounts
          .open
          .not_demo
          .not_pending_closure
          .each do |account|
            statement =
              Statements::Upserter.new(
                account: account,
                month: month,
                year: year,
                skip_notifications: skip_notifications
              ).process
          end
        date = Date.parse("#{year}-#{month}-01")
        team.members.each do |user|
          ikey =
            begin
              IdempotencyKey.create(
                key:
                  "#{self.class.name}.#{date.strftime('%Y-%m-%d')}.#{user.id}",
                location: self.class.name
              )
            rescue ActiveRecord::RecordNotUnique
              nil
            end

          if ikey&.persisted?
            AccountMailer.monthly_statement(user: user, date: date).deliver
          end
        end
      else
        Statement.enqueue_all_account_monthly_statements(
          month: month,
          year: year,
          skip_notifications: skip_notifications
        )
      end
    end
  end
end
